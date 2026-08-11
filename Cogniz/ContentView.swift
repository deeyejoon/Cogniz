import SwiftUI
import Combine
import Charts

struct ContentView: View {
    @AppStorage("trackedAppsData") private var trackedAppsData: Data = Data()
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false

    @AppStorage("debug_lastStartAttempt") private var debugLastStartAttempt: Double = 0
    @AppStorage("debug_lastStartResult") private var debugLastStartResult: String = "none yet"

    @State private var showDebug = false
    @State private var showAddApp = false
    @State private var newAppName = ""
    @State private var refreshTick = 0

    private let refreshTimer = Timer.publish(
        every: 1,
        on: .main,
        in: .common
    ).autoconnect()

    private var trackedApps: [String] {
        (try? JSONDecoder().decode([String].self, from: trackedAppsData)) ?? []
    }

    private var activeSessionApp: String? {
        UserDefaults.standard.string(forKey: "activeSessionApp")
    }

    private func totalSeconds(for app: String) -> Double {
        let stored = UserDefaults.standard.double(forKey: "accumulated_\(app)")

        guard activeSessionApp == app else {
            return stored
        }

        let realStartRaw = UserDefaults.standard.double(
            forKey: "realSessionStart_\(app)"
        )

        guard realStartRaw > 0 else {
            return stored
        }

        let realStart = Date(timeIntervalSinceReferenceDate: realStartRaw)

        return stored + Date().timeIntervalSince(realStart)
    }

    private var totalTrackedSeconds: Double {
        trackedApps.reduce(0) {
            $0 + totalSeconds(for: $1)
        }
    }

    private func formattedDuration(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded()))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60

        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else if minutes > 0 {
            return "\(minutes)m \(secs)s"
        } else {
            return "\(secs)s"
        }
    }

    private func setTrackedApps(_ apps: [String]) {
        trackedAppsData = (try? JSONEncoder().encode(apps)) ?? Data()
    }

    private func isEnabled(_ app: String) -> Bool {
        UserDefaults.standard.bool(forKey: "enabled_\(app)")
    }

    private func setEnabled(_ app: String, _ value: Bool) {
        UserDefaults.standard.set(value, forKey: "enabled_\(app)")

        // If the user disables the app that is currently being tracked,
        // end that session immediately.
        if !value && activeSessionApp == app {
            Task {
                _ = try? await EndSessionIntent().perform()
            }
        }
    }

    var body: some View {
        Group {
            if hasCompletedOnboarding {
                mainAppView
            } else {
                OnboardingView()
            }
        }
        .preferredColorScheme(.light)
    }

    private var mainAppView: some View {
        NavigationStack {
            ZStack {
                Color.cognizBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        header
                        totalsSection
                        appsSection
                    }
                    .padding(20)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .onReceive(refreshTimer) { _ in
            if activeSessionApp != nil {
                refreshTick += 1
            }
        }
        .alert("Add App", isPresented: $showAddApp) {
            TextField("App name (e.g. TikTok)", text: $newAppName)

            Button("Add") {
                let trimmed = newAppName.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )

                guard !trimmed.isEmpty,
                      !trackedApps.contains(trimmed) else {
                    newAppName = ""
                    return
                }

                var apps = trackedApps
                apps.append(trimmed)

                setTrackedApps(apps)
                setEnabled(trimmed, true)

                newAppName = ""
            }

            Button("Cancel", role: .cancel) {
                newAppName = ""
            }
        } message: {
            Text(
                "Type the app's name exactly as it appears in the Shortcuts app."
            )
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Cogniz")
                .font(.system(.largeTitle, design: .serif).weight(.bold))
                .foregroundStyle(Color.cognizTextPrimary)

            Text("See your time. Decide for yourself.")
                .font(.system(.subheadline))
                .foregroundStyle(Color.cognizTextSecondary)
        }
        .padding(.top, 12)
    }

    private var totalsSection: some View {
        let apps = trackedApps
        let totals = apps.map {
            ($0, totalSeconds(for: $0))
        }

        return VStack(alignment: .leading, spacing: 16) {
            Text("TODAY")
                .font(.system(.caption).weight(.semibold))
                .foregroundStyle(Color.cognizTextSecondary)
                .tracking(1.2)
                .padding(.horizontal, 4)

            if apps.isEmpty {
                Text("Add an app below to start seeing daily totals.")
                    .font(.system(.footnote))
                    .foregroundStyle(Color.cognizTextSecondary)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.cognizCard)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 14,
                            style: .continuous
                        )
                    )
                    .overlay(
                        RoundedRectangle(
                            cornerRadius: 14,
                            style: .continuous
                        )
                        .stroke(
                            Color.cognizTextPrimary.opacity(0.08),
                            lineWidth: 1
                        )
                    )
            } else {
                VStack(spacing: 18) {
                    Text(formattedDuration(totalTrackedSeconds))
                        .font(
                            .system(
                                size: 34,
                                weight: .semibold,
                                design: .rounded
                            )
                        )
                        .monospacedDigit()
                        .foregroundStyle(Color.cognizTextPrimary)
                        .frame(maxWidth: .infinity, alignment: .center)

                    if totalTrackedSeconds > 0 {
                        Chart {
                            ForEach(totals, id: \.0) { entry in
                                if entry.1 > 0 {
                                    SectorMark(
                                        angle: .value(
                                            "Time",
                                            entry.1
                                        ),
                                        innerRadius: .ratio(0.58),
                                        angularInset: 2
                                    )
                                    .foregroundStyle(
                                        by: .value(
                                            "App",
                                            entry.0
                                        )
                                    )
                                    .cornerRadius(4)
                                }
                            }
                        }
                        .chartLegend(position: .bottom, spacing: 12)
                        .frame(height: 260)
                        .padding(.horizontal, 4)
                    } else {
                        ZStack {
                            Circle()
                                .stroke(
                                    Color.cognizDivider,
                                    lineWidth: 28
                                )

                            Text("No time tracked")
                                .font(.system(.footnote))
                                .foregroundStyle(
                                    Color.cognizTextSecondary
                                )
                        }
                        .frame(height: 220)
                    }

                    VStack(spacing: 1) {
                        ForEach(
                            Array(totals.enumerated()),
                            id: \.element.0
                        ) { index, entry in
                            totalRow(
                                name: entry.0,
                                seconds: entry.1
                            )

                            if index < totals.count - 1 {
                                Divider()
                                    .background(Color.cognizDivider)
                            }
                        }
                    }
                    .background(Color.cognizCard)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 14,
                            style: .continuous
                        )
                    )
                    .overlay(
                        RoundedRectangle(
                            cornerRadius: 14,
                            style: .continuous
                        )
                        .stroke(
                            Color.cognizTextPrimary.opacity(0.08),
                            lineWidth: 1
                        )
                    )
                }
            }
        }
    }

    private func totalRow(
        name: String,
        seconds: Double
    ) -> some View {
        let isLive = activeSessionApp == name

        return HStack(spacing: 16) {
            AppIconView(name: name)

            Text(name)
                .font(.system(.body))
                .foregroundStyle(Color.cognizTextPrimary)

            if isLive {
                Circle()
                    .fill(Color.cognizAccent)
                    .frame(width: 6, height: 6)
            }

            Spacer()

            Text(formattedDuration(seconds))
                .font(.system(.body).weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(
                    isLive
                    ? Color.cognizAccent
                    : Color.cognizTextPrimary
                )
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private var appsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("TRACKED APPS")
                    .font(.system(.caption).weight(.semibold))
                    .foregroundStyle(Color.cognizTextSecondary)
                    .tracking(1.2)

                Spacer()

                Button {
                    showAddApp = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(Color.cognizAccent)
                }
            }
            .padding(.horizontal, 4)

            if trackedApps.isEmpty {
                Text("No apps added yet. Tap + to add one.")
                    .font(.system(.footnote))
                    .foregroundStyle(Color.cognizTextSecondary)
                    .padding(16)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                    .background(Color.cognizCard)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 14,
                            style: .continuous
                        )
                    )
                    .overlay(
                        RoundedRectangle(
                            cornerRadius: 14,
                            style: .continuous
                        )
                        .stroke(
                            Color.cognizTextPrimary.opacity(0.08),
                            lineWidth: 1
                        )
                    )
            } else {
                VStack(spacing: 1) {
                    ForEach(
                        Array(trackedApps.enumerated()),
                        id: \.element
                    ) { index, app in
                        appRow(name: app)

                        if index < trackedApps.count - 1 {
                            Divider()
                                .background(Color.cognizDivider)
                        }
                    }
                }
                .background(Color.cognizCard)
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 14,
                        style: .continuous
                    )
                )
                .overlay(
                    RoundedRectangle(
                        cornerRadius: 14,
                        style: .continuous
                    )
                    .stroke(
                        Color.cognizTextPrimary.opacity(0.08),
                        lineWidth: 1
                    )
                )
            }
        }
    }

    private func appRow(name: String) -> some View {
        HStack(spacing: 16) {
            AppIconView(name: name)

            Text(name)
                .font(.system(.body))
                .foregroundStyle(Color.cognizTextPrimary)

            Spacer()

            Toggle(
                "",
                isOn: Binding(
                    get: {
                        isEnabled(name)
                    },
                    set: { newValue in
                        setEnabled(name, newValue)
                    }
                )
            )
            .labelsHidden()
            .tint(Color.cognizAccent)

            Button {
                if activeSessionApp == name {
                    Task {
                        _ = try? await EndSessionIntent().perform()
                    }
                }

                var apps = trackedApps
                apps.removeAll { $0 == name }
                setTrackedApps(apps)
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(
                        Color.cognizTextSecondary.opacity(0.5)
                    )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

#Preview {
    ContentView()
}
