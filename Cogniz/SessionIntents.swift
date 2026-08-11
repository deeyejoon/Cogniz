import AppIntents
import ActivityKit
import UIKit

// MARK: - Start Intents

struct StartYouTubeSessionIntent: LiveActivityIntent {
    static var title: LocalizedStringResource =
        "Start YouTube Session"

    static var description =
        IntentDescription("Starts a live timer for YouTube.")

    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        await startSession(appName: "YouTube")
        return .result()
    }
}

struct StartInstagramSessionIntent: LiveActivityIntent {
    static var title: LocalizedStringResource =
        "Start Instagram Session"

    static var description =
        IntentDescription("Starts a live timer for Instagram.")

    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        await startSession(appName: "Instagram")
        return .result()
    }
}

struct StartNetflixSessionIntent: LiveActivityIntent {
    static var title: LocalizedStringResource =
        "Start Netflix Session"

    static var description =
        IntentDescription("Starts a live timer for Netflix.")

    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        await startSession(appName: "Netflix")
        return .result()
    }
}

// MARK: - End Session

struct EndSessionIntent: LiveActivityIntent {
    static var title: LocalizedStringResource =
        "End Cogniz Session"

    static var description =
        IntentDescription("Ends the live timer.")

    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        endActiveSession()
        await endLiveActivities()

        return .result()
    }
}

// MARK: - Session Helpers

private func todayKey() -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter.string(from: Date())
}

private func resetIfNewDay() {
    let today = todayKey()
    let lastResetDay =
        UserDefaults.standard.string(
            forKey: "lastResetDay"
        ) ?? ""

    guard lastResetDay != today else {
        return
    }

    if let data = UserDefaults.standard.data(
        forKey: "trackedAppsData"
    ),
       let apps = try? JSONDecoder().decode(
        [String].self,
        from: data
       ) {
        for app in apps {
            UserDefaults.standard.set(
                0.0,
                forKey: "accumulated_\(app)"
            )
        }
    }

    UserDefaults.standard.set(
        today,
        forKey: "lastResetDay"
    )
}

@MainActor
private func endActiveSession() {
    guard let activeApp =
        UserDefaults.standard.string(
            forKey: "activeSessionApp"
        )
    else {
        return
    }

    let realStartRaw =
        UserDefaults.standard.double(
            forKey: "realSessionStart_\(activeApp)"
        )

    if realStartRaw > 0 {
        let realStart =
            Date(
                timeIntervalSinceReferenceDate:
                    realStartRaw
            )

        let elapsed =
            Date().timeIntervalSince(realStart)

        let accumulatedKey =
            "accumulated_\(activeApp)"

        let previousAccumulated =
            UserDefaults.standard.double(
                forKey: accumulatedKey
            )

        UserDefaults.standard.set(
            previousAccumulated + max(0, elapsed),
            forKey: accumulatedKey
        )
    }

    UserDefaults.standard.removeObject(
        forKey: "activeSessionApp"
    )

    UserDefaults.standard.removeObject(
        forKey: "realSessionStart_\(activeApp)"
    )
}

@MainActor
private func endLiveActivities() async {
    for activity
        in Activity<CognizWidgetAttributes>.activities {
        await activity.end(
            nil,
            dismissalPolicy: .immediate
        )
    }
}

// MARK: - Start Session

@MainActor
func startSession(appName: String) async {
    UserDefaults.standard.set(
        Date().timeIntervalSinceReferenceDate,
        forKey: "debug_lastStartAttempt"
    )

    UserDefaults.standard.set(
        "intent fired with appName: '\(appName)'",
        forKey: "debug_lastStartResult"
    )

    // The global isTimerEnabled check has intentionally
    // been removed. Each app now controls its own timer.

    let enabledKey = "enabled_\(appName)"

    guard UserDefaults.standard.bool(
        forKey: enabledKey
    ) else {
        UserDefaults.standard.set(
            "blocked: '\(appName)' toggle is OFF",
            forKey: "debug_lastStartResult"
        )
        return
    }

    resetIfNewDay()

    // If another app is currently active, close that
    // session before starting the new one.
    if let activeApp =
        UserDefaults.standard.string(
            forKey: "activeSessionApp"
        ),
       activeApp != appName {
        endActiveSession()
    }

    await endLiveActivities()

    UINotificationFeedbackGenerator()
        .notificationOccurred(.success)

    let accumulatedSoFar =
        UserDefaults.standard.double(
            forKey: "accumulated_\(appName)"
        )

    let now = Date()

    UserDefaults.standard.set(
        now.timeIntervalSinceReferenceDate,
        forKey: "realSessionStart_\(appName)"
    )

    UserDefaults.standard.set(
        appName,
        forKey: "activeSessionApp"
    )

    // The Live Activity starts at the beginning of the
    // day's accumulated time so that the displayed timer
    // represents the app's total time for today.
    let displayedStartTime =
        now.addingTimeInterval(-accumulatedSoFar)

    let attributes =
        CognizWidgetAttributes(
            appName: appName
        )

    let state =
        CognizWidgetAttributes.ContentState(
            startTime: displayedStartTime
        )

    do {
        _ = try Activity.request(
            attributes: attributes,
            content: .init(
                state: state,
                staleDate: nil
            )
        )

        UserDefaults.standard.set(
            "success",
            forKey: "debug_lastStartResult"
        )
    } catch {
        UserDefaults.standard.set(
            "error: \(error)",
            forKey: "debug_lastStartResult"
        )

        // Don't leave a session recorded as active if
        // the Live Activity failed to start.
        UserDefaults.standard.removeObject(
            forKey: "activeSessionApp"
        )

        UserDefaults.standard.removeObject(
            forKey: "realSessionStart_\(appName)"
        )

        UINotificationFeedbackGenerator()
            .notificationOccurred(.error)
    }
}

// MARK: - Shortcuts

struct CognizShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartYouTubeSessionIntent(),
            phrases: [
                "Start YouTube session with \(.applicationName)"
            ],
            shortTitle: "Start YouTube Session",
            systemImageName: "timer"
        )

        AppShortcut(
            intent: StartInstagramSessionIntent(),
            phrases: [
                "Start Instagram session with \(.applicationName)"
            ],
            shortTitle: "Start Instagram Session",
            systemImageName: "timer"
        )

        AppShortcut(
            intent: StartNetflixSessionIntent(),
            phrases: [
                "Start Netflix session with \(.applicationName)"
            ],
            shortTitle: "Start Netflix Session",
            systemImageName: "timer"
        )

        AppShortcut(
            intent: EndSessionIntent(),
            phrases: [
                "End Cogniz session with \(.applicationName)"
            ],
            shortTitle: "End Session",
            systemImageName: "timer"
        )
    }
}
