import SwiftUI
import UserNotifications

struct OnboardingView: View {
    @AppStorage("trackedAppsData") private var trackedAppsData: Data = Data()
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false

    private enum Stage {
        case welcome
        case selectApps
        case permissions
    }

    private static let starterApps = [
        "YouTube",
        "Instagram",
        "TikTok",
        "Netflix",
        "Twitter",
        "Snapchat",
        "Reddit",
        "Spotify"
    ]

    @State private var stage: Stage = .welcome
    @State private var selectedApps: Set<String> = []
    @State private var notificationsRequested = false

    @State private var rippleActive = false
    @State private var rippleScale: CGFloat = 0.01
    @State private var buttonPressed = false

    var body: some View {
        ZStack {
            Color.cognizBackground
                .ignoresSafeArea()

            Group {
                switch stage {
                case .welcome:
                    welcomeView
                        .transition(.opacity)

                case .selectApps:
                    selectAppsView
                        .transition(
                            .asymmetric(
                                insertion: .scale(scale: 1.06)
                                    .combined(with: .opacity),
                                removal: .opacity
                            )
                        )

                case .permissions:
                    permissionsView
                        .transition(
                            .asymmetric(
                                insertion: .move(edge: .trailing)
                                    .combined(with: .opacity),
                                removal: .move(edge: .leading)
                                    .combined(with: .opacity)
                            )
                        )
                }
            }

            rippleOverlay
        }
    }

    // MARK: - Welcome

    private var welcomeView: some View {
        VStack(spacing: 18) {
            Spacer()

            VStack(spacing: 10) {
                Text("Cogniz")
                    .font(
                        .system(
                            .largeTitle,
                            design: .serif
                        )
                        .weight(.bold)
                    )
                    .foregroundStyle(Color.cognizTextPrimary)

                Text("See your time. Decide for yourself.")
                    .font(.system(.subheadline))
                    .foregroundStyle(Color.cognizTextSecondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()

            Button {
                startTracking()
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.cognizAccent)

                    Text("Start\nTracking")
                        .font(
                            .system(
                                .title3,
                                design: .rounded
                            )
                            .weight(.bold)
                        )
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                }
                .frame(width: 168, height: 168)
                .scaleEffect(buttonPressed ? 0.94 : 1)
            }
            .buttonStyle(.plain)

            Spacer()
            Spacer()
        }
        .padding(32)
    }

    private func startTracking() {
        let generator = UIImpactFeedbackGenerator(
            style: .medium
        )
        generator.impactOccurred()

        withAnimation(.easeOut(duration: 0.15)) {
            buttonPressed = true
        }

        withAnimation(.easeOut(duration: 0.6)) {
            rippleActive = true
            rippleScale = 1
        }

        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.15
        ) {
            withAnimation(.easeOut(duration: 0.15)) {
                buttonPressed = false
            }
        }

        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.4
        ) {
            withAnimation(
                .spring(
                    response: 0.55,
                    dampingFraction: 0.82
                )
            ) {
                stage = .selectApps
            }
        }

        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.85
        ) {
            rippleActive = false
            rippleScale = 0.01
        }
    }

    private var rippleOverlay: some View {
        GeometryReader { geo in
            let diameter = sqrt(
                pow(geo.size.width, 2) +
                pow(geo.size.height, 2)
            ) * 2.1

            Circle()
                .fill(Color.cognizAccent)
                .frame(
                    width: diameter,
                    height: diameter
                )
                .scaleEffect(rippleScale)
                .position(
                    x: geo.size.width / 2,
                    y: geo.size.height / 2
                )
                .opacity(rippleActive ? 1 : 0)
                .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }

    // MARK: - Select apps

    private var selectAppsView: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 6) {
                Text("What do you want to track?")
                    .font(
                        .system(
                            .title2,
                            design: .serif
                        )
                        .weight(.bold)
                    )
                    .foregroundStyle(Color.cognizTextPrimary)

                Text(
                    "Pick a first batch — you can add more anytime."
                )
                .font(.system(.subheadline))
                .foregroundStyle(Color.cognizTextSecondary)
            }
            .padding(.top, 12)

            ScrollView {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ],
                    spacing: 12
                ) {
                    ForEach(
                        Self.starterApps,
                        id: \.self
                    ) { app in
                        appChip(app)
                    }
                }
            }

            Spacer(minLength: 0)

            Button {
                withAnimation(
                    .spring(
                        response: 0.5,
                        dampingFraction: 0.85
                    )
                ) {
                    stage = .permissions
                }
            } label: {
                Text("Continue")
                    .font(
                        .system(
                            .body,
                            design: .rounded
                        )
                        .weight(.semibold)
                    )
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.cognizAccent)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous
                        )
                    )
            }
        }
        .padding(24)
    }

    private func appChip(_ app: String) -> some View {
        let isSelected = selectedApps.contains(app)

        return Button {
            let generator = UISelectionFeedbackGenerator()
            generator.selectionChanged()

            if isSelected {
                selectedApps.remove(app)
            } else {
                selectedApps.insert(app)
            }
        } label: {
            HStack(spacing: 10) {
                AppIconView(
                    name: app,
                    size: 28
                )

                Text(app)
                    .font(
                        .system(
                            .subheadline,
                            design: .rounded
                        )
                        .weight(.medium)
                    )
                    .foregroundStyle(Color.cognizTextPrimary)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(
                isSelected
                ? Color.cognizAccentMuted
                : Color.cognizCard
            )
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
                    isSelected
                    ? Color.cognizAccent
                    : Color.cognizTextPrimary.opacity(0.08),
                    lineWidth: isSelected ? 1.5 : 1
                )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Permissions

    private var permissionsView: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Almost there")
                    .font(
                        .system(
                            .title2,
                            design: .serif
                        )
                        .weight(.bold)
                    )
                    .foregroundStyle(Color.cognizTextPrimary)

                Text("A couple things Cogniz needs to work.")
                    .font(.system(.subheadline))
                    .foregroundStyle(Color.cognizTextSecondary)
            }
            .padding(.top, 12)

            VStack(spacing: 1) {
                permissionRow(
                    icon: "bell.fill",
                    title: "Notifications",
                    description: notificationsRequested
                        ? "Requested."
                        : "Optional, for any alerts Cogniz sends.",
                    actionLabel: notificationsRequested
                        ? nil
                        : "Enable",
                    action: notificationsRequested
                        ? nil
                        : { requestNotifications() }
                )

                Divider()
                    .background(Color.cognizDivider)

                permissionRow(
                    icon: "bolt.fill",
                    title: "Shortcuts automations",
                    description:
                        "Set up separately in the Shortcuts app — Cogniz can't request this one for you.",
                    actionLabel: "Open",
                    action: openShortcutsApp
                )
            }
            .background(Color.cognizCard)
            .clipShape(
                RoundedRectangle(
                    cornerRadius: 16,
                    style: .continuous
                )
            )
            .overlay(
                RoundedRectangle(
                    cornerRadius: 16,
                    style: .continuous
                )
                .stroke(
                    Color.cognizTextPrimary,
                    lineWidth: 1
                )
                .opacity(0.08)
            )

            Spacer(minLength: 0)

            Button {
                finishOnboarding()
            } label: {
                Text("Get Started")
                    .font(
                        .system(
                            .body,
                            design: .rounded
                        )
                        .weight(.semibold)
                    )
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.cognizAccent)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous
                        )
                    )
            }
        }
        .padding(24)
    }

    private func permissionRow(
        icon: String,
        title: String,
        description: String,
        actionLabel: String? = nil,
        action: (() -> Void)? = nil
    ) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(
                    .system(
                        size: 16,
                        weight: .medium
                    )
                )
                .foregroundStyle(Color.cognizAccent)
                .frame(width: 32, height: 32)
                .background(
                    Color.cognizAccent.opacity(0.16)
                )
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(
                        .system(
                            .subheadline,
                            design: .rounded
                        )
                        .weight(.semibold)
                    )
                    .foregroundStyle(Color.cognizTextPrimary)

                Text(description)
                    .font(.system(.caption))
                    .foregroundStyle(Color.cognizTextSecondary)
            }

            Spacer()

            if let label = actionLabel,
               let action = action {
                Button(label, action: action)
                    .font(
                        .system(
                            .footnote,
                            design: .rounded
                        )
                        .weight(.semibold)
                    )
                    .foregroundStyle(Color.cognizAccent)
            }
        }
        .padding(14)
    }

    private func requestNotifications() {
        UNUserNotificationCenter.current()
            .requestAuthorization(
                options: [.alert, .sound, .badge]
            ) { _, _ in
                DispatchQueue.main.async {
                    notificationsRequested = true
                }
            }
    }

    private func openShortcutsApp() {
        if let url = URL(string: "shortcuts://"),
           UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }

    private func finishOnboarding() {
        trackedAppsData = (
            try? JSONEncoder().encode(
                Array(selectedApps)
            )
        ) ?? Data()

        for app in selectedApps {
            UserDefaults.standard.set(
                true,
                forKey: "enabled_\(app)"
            )
        }

        withAnimation(.easeInOut(duration: 0.5)) {
            hasCompletedOnboarding = true
        }
    }
}

#Preview {
    OnboardingView()
}
