import AppIntents
import ActivityKit
import UIKit

//Triggered via shortcuts and starts sessions for respective apps without opening the apps themselves
struct StartYouTubeSessionIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Start YouTube Session"
    static var description = IntentDescription("Starts a live timer for YouTube.")
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        await startSession(appName: "YouTube")
        return .result()
    }
}

struct StartInstagramSessionIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Start Instagram Session"
    static var description = IntentDescription("Starts a live timer for Instagram.")
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        await startSession(appName: "Instagram")
        return .result()
    }
}

struct StartNetflixSessionIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Start Netflix Session"
    static var description = IntentDescription("Starts a live timer for Netflix.")
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        await startSession(appName: "Netflix")
        return .result()
    }
}


//Calculates time spent in the active app session, updates total time in userdata, and clears active session state, and ends any running dynamic island or live activity widgets immediately
struct EndSessionIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "End Cogniz Session"
    static var description = IntentDescription("Ends the live timer.")
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        if let activeApp = UserDefaults.standard.string(forKey: "activeSessionApp") {
            let realStartRaw = UserDefaults.standard.double(forKey: "realSessionStart_\(activeApp)")
            if realStartRaw > 0 {
                let realStart = Date(timeIntervalSinceReferenceDate: realStartRaw)
                let elapsed = Date().timeIntervalSince(realStart)
                let accumulatedKey = "accumulated_\(activeApp)"
                let previousAccumulated = UserDefaults.standard.double(forKey: accumulatedKey)
                UserDefaults.standard.set(previousAccumulated + elapsed, forKey: accumulatedKey)
            }
            UserDefaults.standard.removeObject(forKey: "activeSessionApp")
        }

        for activity in Activity<DynamicIslandDemoWidgetAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        return .result()
    }
}

//helper function that returns date in standard 2000-01-30 format for tracking calendar days and 24 hour periods
private func todayKey() -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter.string(from: Date())
}

//If current day is different from lastresetday then the screentime values reset to 0!
private func resetIfNewDay() {
    let today = todayKey()
    let lastResetDay = UserDefaults.standard.string(forKey: "lastResetDay") ?? ""
    guard lastResetDay != today else { return }

    if let data = UserDefaults.standard.data(forKey: "trackedAppsData"),
       let apps = try? JSONDecoder().decode([String].self, from: data) {
        for app in apps {
            UserDefaults.standard.set(0.0, forKey: "accumulated_\(app)")
        }
    }
    UserDefaults.standard.set(today, forKey: "lastResetDay")
}

//validates that the app toggle switches actually function, calls reset for new days, haptic feedback (optional), ends active live activities to prevent duplicate timers, sets timer to existign elapsed times until daily reset.
@MainActor
func startSession(appName: String) async {
    UserDefaults.standard.set(Date().timeIntervalSinceReferenceDate, forKey: "debug_lastStartAttempt")
    UserDefaults.standard.set("intent fired with appName: '\(appName)'", forKey: "debug_lastStartResult")

    guard UserDefaults.standard.bool(forKey: "isTimerEnabled") else {
        UserDefaults.standard.set("blocked: master timer toggle is OFF", forKey: "debug_lastStartResult")
        return
    }

    let enabledKey = "enabled_\(appName)"
    guard UserDefaults.standard.bool(forKey: enabledKey) else {
        UserDefaults.standard.set("blocked: '\(appName)' toggle is OFF", forKey: "debug_lastStartResult")
        return
    }

    resetIfNewDay()

    UINotificationFeedbackGenerator().notificationOccurred(.success)

    for activity in Activity<DynamicIslandDemoWidgetAttributes>.activities {
        await activity.end(nil, dismissalPolicy: .immediate)
    }

    let accumulatedSoFar = UserDefaults.standard.double(forKey: "accumulated_\(appName)")

    UserDefaults.standard.set(Date().timeIntervalSinceReferenceDate, forKey: "realSessionStart_\(appName)")
    UserDefaults.standard.set(appName, forKey: "activeSessionApp")

    let displayedStartTime = Date().addingTimeInterval(-accumulatedSoFar)

    let attributes = DynamicIslandDemoWidgetAttributes(appName: appName)
    let state = DynamicIslandDemoWidgetAttributes.ContentState(startTime: displayedStartTime)

    do {
        _ = try Activity.request(
            attributes: attributes,
            content: .init(state: state, staleDate: nil)
        )
        UserDefaults.standard.set("success", forKey: "debug_lastStartResult")
    } catch {
        UserDefaults.standard.set("error: \(error)", forKey: "debug_lastStartResult")
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}

//registers the apps shortcuts with the system
struct WatchitShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartYouTubeSessionIntent(),
            phrases: ["Start YouTube session in \(.applicationName)"],
            shortTitle: "Start YouTube Session",
            systemImageName: "timer"
        )
        AppShortcut(
            intent: StartInstagramSessionIntent(),
            phrases: ["Start Instagram session in \(.applicationName)"],
            shortTitle: "Start Instagram Session",
            systemImageName: "timer"
        )
        AppShortcut(
            intent: StartNetflixSessionIntent(),
            phrases: ["Start Netflix session in \(.applicationName)"],
            shortTitle: "Start Netflix Session",
            systemImageName: "timer"
        )
        AppShortcut(
            intent: EndSessionIntent(),
            phrases: ["End session in \(.applicationName)"],
            shortTitle: "End Session",
            systemImageName: "timer"
        )
    }
}
