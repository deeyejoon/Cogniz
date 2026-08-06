import SwiftUI

struct ContentView: View {
    @AppStorage("isTimerEnabled") private var isTimerEnabled: Bool = false
    @AppStorage("trackedAppsData") private var trackedAppsData: Data = Data()

    @AppStorage("debug_lastStartAttempt") private var debugLastStartAttempt: Double = 0
    @AppStorage("debug_lastStartResult") private var debugLastStartResult: String = "none yet"

    @State private var showDebug = false
    @State private var showAddApp = false
    @State private var newAppName = ""

    private var trackedApps: [String] {
        (try? JSONDecoder().decode([String].self, from: trackedAppsData)) ?? []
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
        NavigationStack {
            ZStack {
                Color.cognizBackground.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        header
                        masterToggleCard
                        appsSection
                        debugSection
                    }
                    .padding(20)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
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
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .foregroundStyle(Color.cognizTextPrimary)
            Text("See your time. Decide for yourself.")
                .font(.system(.subheadline, design: .rounded))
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
                .background(Color.cognizAccent.opacity(0.15))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text("Screentime Timer")
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .foregroundStyle(Color.cognizTextPrimary)
                Text(isTimerEnabled ? "Watching your tracked apps" : "Turned off")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(Color.cognizTextSecondary)
            }

            Spacer()

            Toggle("", isOn: $isTimerEnabled)
                .labelsHidden()
                .tint(Color.cognizAccent)
        }
        .padding(18)
        .background(Color.cognizCard)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var appsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("TRACKED APPS")
                    .font(.system(.caption, design: .rounded).weight(.semibold))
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
                    .font(.system(.footnote, design: .rounded))
                    .foregroundStyle(Color.cognizTextSecondary)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.cognizCard)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            } else {
                VStack(spacing: 1) {
                    ForEach(Array(trackedApps.enumerated()), id: \.element) { index, app in
                        appRow(name: app)
                        if index < trackedApps.count - 1 {
                            Divider().background(Color.cognizBackground)
                        }
                    }
                }
                .background(Color.cognizCard)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        }
    }

    private func appRow(name: String) -> some View {
        HStack(spacing: 16) {
            Image(systemName: "app.fill")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(Color.cognizAccent.gradient)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

            Text(name)
                .font(.system(.body, design: .rounded))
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
