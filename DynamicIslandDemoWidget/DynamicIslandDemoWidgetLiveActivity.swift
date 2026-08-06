import ActivityKit
import WidgetKit
import SwiftUI
import AppIntents

struct DynamicIslandDemoWidgetAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var startTime: Date
    }
    var appName: String
}

struct DynamicIslandDemoWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DynamicIslandDemoWidgetAttributes.self) { context in
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.cognizAccent.opacity(0.18))
                        .frame(width: 40, height: 40)
                    Image(systemName: "hourglass")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(Color.cognizAccent)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(context.attributes.appName)
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(Color.cognizTextPrimary)
                    Text("Session running")
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(Color.cognizTextSecondary)
                }

                Spacer()

                Text("\(Text(timerInterval: context.state.startTime...Date.distantFuture, countsDown: false))")
                    .font(.system(.title3, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color.cognizAccent)

                Button(intent: EndSessionIntent()) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.cognizTextSecondary)
                        .frame(width: 28, height: 28)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .activityBackgroundTint(Color.cognizBackground)
            .activitySystemActionForegroundColor(Color.cognizTextPrimary)

        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    ZStack {
                        Circle()
                            .fill(Color.cognizAccent.opacity(0.18))
                            .frame(width: 32, height: 32)
                        Image(systemName: "hourglass")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color.cognizAccent)
                    }
                    .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(Text(timerInterval: context.state.startTime...Date.distantFuture, countsDown: false))")
                        .font(.system(.title2, design: .rounded).weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(Color.cognizAccent)
                        .padding(.trailing, 4)
                }

                DynamicIslandExpandedRegion(.center) {
                    Text(context.attributes.appName)
                        .font(.system(.footnote, design: .rounded).weight(.medium))
                        .foregroundStyle(Color.cognizTextSecondary)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    Button(intent: EndSessionIntent()) {
                        Text("End Session")
                            .font(.system(.footnote, design: .rounded).weight(.semibold))
                            .foregroundStyle(Color.cognizTextPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }

            } compactLeading: {
                Image(systemName: "hourglass")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.cognizAccent)

            } compactTrailing: {
                Text(timerInterval: context.state.startTime...Date.distantFuture, countsDown: false)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color.cognizAccent)
                    .frame(width: 42)

            } minimal: {
                Image(systemName: "hourglass")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.cognizAccent)
            }
        }
    }
}
