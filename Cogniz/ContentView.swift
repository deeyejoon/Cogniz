import SwiftUI
import Combine

struct ContentView: View {
    @AppStorage("isTimerEnabled") private var isTimerEnabled: Bool = false
    @AppStorage("trackedAppsData") private var trackedAppsData: Data = Data()
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false

    @AppStorage("debug_lastStartAttempt") private var debugLastStartAttempt: Double = 0
    @AppStorage("debug_lastStartResult") private var debugLastStartResult: String = "none yet"

    @State private var showDebug = false
    @State private var showAddApp = false
    @State private var newAppName = ""
    @State private var refreshTick = 0

    private let refreshTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var trackedApps: [String] {
        (try? JSONDecoder().decode([String].self, from: trackedAppsData)) ?? []
    }

    private var activeSessionApp: String? {
        UserDefaults.standard.string(forKey: "activeSessionApp")
    }

    // Live-adjusted total for one app: stored accumulated time, plus elapsed
    // time since realSessionStart if this app currently has a running session.
    private func totalSeconds(for app: String) -> Double {
        let stored = UserDefaults.standard.double(forKey: "accumulated_\(app)")
        guard activeSessionApp == app else { return stored }

        let realStartRaw = UserDefaults.standard.double(forKey: "realSessionStart_\(app)")
        guard realStartRaw > 0 else { return stored }

        let realStart = Date(timeIntervalSinceReferenceDate: realStartRaw)
        return stored + Date().timeIntervalSince(realStart)
    }

    private func formattedDuration(_ seconds: Double) -> String {
        let total = Int(seconds.rounded())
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
                Color.cognizBackground.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        header
                        masterToggleCard
                        totalsSection
                        appsSection
                        debugSection
                    }
                    .padding(20)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .onReceive(refreshTimer) { _ in
            // Only force a redraw if something is actually live; otherwise
            // leave the view alone so we're not refreshing for no reason.
            if activeSessionApp != nil {
                refreshTick += 1
            }
        }
        .alert("Add App", isPresented: $showAddApp) {
            TextField("App name (e.g. TikTok)", text: $newAppName)
            Button("Add") {
                let trimmed = newAppName.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty, !trackedApps.contains(trimmed) else {
                    newAppName = ""
                    return
                }
                var apps = trackedApps
                apps.append(trimmed)
                setTrackedApps(apps)
                setEnabled(trimmed, true)
                newAppName = ""
            }
            Button("Cancel", role: .cancel) { newAppName = "" }
        } message: {
            Text("Type the app's name exactly as it appears in the Shortcuts app.")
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

    private var masterToggleCard: some View {
        HStack(spacing: 16) {
            Image(systemName: "hourglass")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Color.cognizAccent)
                .frame(width: 44, height: 44)
                .background(Color.cognizAccent.opacity(0.14))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text("Screentime Timer")
                    .font(.system(.body).weight(.semibold))
                    .foregroundStyle(Color.cognizTextPrimary)
                Text(isTimerEnabled ? "Watching your tracked apps" : "Turned off")
                    .font(.system(.caption))
                    .foregroundStyle(Color.cognizTextSecondary)
            }

            Spacer()

            Toggle("", isOn: $isTimerEnabled)
                .labelsHidden()
                .tint(Color.cognizAccent)
        }
        .padding(18)
        .background(Color.cognizCard)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.cognizTextPrimary.opacity(0.08), lineWidth: 1)
        )
    }

    private var totalsSection: some View {
        let apps = trackedApps
        let totals = apps.map { ($0, totalSeconds(for: $0)) }
        let maxTotal = max(totals.map(\.1).max() ?? 0, 1)

        return VStack(alignment: .leading, spacing: 12) {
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
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.cognizTextPrimary.opacity(0.08), lineWidth: 1)
                    )
            } else {
                VStack(spacing: 1) {
                    ForEach(Array(totals.enumerated()), id: \.element.0) { index, entry in
                        totalRow(name: entry.0, seconds: entry.1, fraction: entry.1 / maxTotal)
                        if index < totals.count - 1 {
                            Divider().background(Color.cognizDivider)
                        }
                    }
                }
                .background(Color.cognizCard)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.cognizTextPrimary.opacity(0.08), lineWidth: 1)
                )
            }
        }
    }

    private func totalRow(name: String, seconds: Double, fraction: Double) -> some View {
        let isLive = activeSessionApp == name
        let clampedFraction = max(0, min(fraction, 1))

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 16) {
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
                    .foregroundStyle(isLive ? Color.cognizAccent : Color.cognizTextPrimary)
            }

            // A measuring-line style bar: hairline track, quarter ticks,
            // and a small marker at the current fill point, rather than a
            // smooth loading-bar capsule.
            GeometryReader { geo in
                let fillWidth = geo.size.width * clampedFraction

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.cognizDivider)
                        .frame(height: 3)

                    Capsule()
                        .fill(isLive ? Color.cognizAccent : Color.cognizAccentMuted)
                        .frame(width: fillWidth, height: 3)

                    ForEach([0.25, 0.5, 0.75], id: \.self) { tick in
                        Rectangle()
                            .fill(Color.cognizTextPrimary.opacity(0.12))
                            .frame(width: 1, height: 8)
                            .position(x: geo.size.width * tick, y: 4)
                    }

                    Circle()
                        .fill(isLive ? Color.cognizAccent : Color.cognizAccentMuted)
                        .frame(width: 7, height: 7)
                        .position(x: fillWidth, y: 4)
                }
            }
            .frame(height: 8)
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
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.cognizCard)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.cognizTextPrimary.opacity(0.08), lineWidth: 1)
                    )
            } else {
                VStack(spacing: 1) {
                    ForEach(Array(trackedApps.enumerated()), id: \.element) { index, app in
                        appRow(name: app)
                        if index < trackedApps.count - 1 {
                            Divider().background(Color.cognizDivider)
                        }
                    }
                }
                .background(Color.cognizCard)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.cognizTextPrimary.opacity(0.08), lineWidth: 1)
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

            Toggle("", isOn: Binding(
                get: { isEnabled(name) },
                set: { setEnabled(name, $0) }
            ))
            .labelsHidden()
            .tint(Color.cognizAccent)

            Button {
                var apps = trackedApps
                apps.removeAll { $0 == name }
                setTrackedApps(apps)
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(Color.cognizTextSecondary.opacity(0.5))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private var debugSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation { showDebug.toggle() }
            } label: {
                HStack {
                    Text("Developer Info")
                        .font(.system(.caption, design: .monospaced))
                    Spacer()
                    Image(systemName: showDebug ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10))
                }
                .foregroundStyle(Color.cognizTextSecondary)
            }

            if showDebug {
                VStack(alignment: .leading, spacing: 4) {
                    Text(debugLastStartAttempt > 0
                         ? "Last start: \(Date(timeIntervalSinceReferenceDate: debugLastStartAttempt).formatted(date: .omitted, time: .standard))"
                         : "Last start: never")
                    Text("Last result: \(debugLastStartResult)")
                }
                .font(.system(.caption2, design: .monospaced))
                .foregroundStyle(Color.cognizTextSecondary.opacity(0.7))
            }
        }
        .padding(.top, 8)
    }
}

#Preview {
    ContentView()
}
