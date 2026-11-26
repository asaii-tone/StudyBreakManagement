import SwiftUI

struct MainView: View {
    @EnvironmentObject private var manager: TimeManager

    var body: some View {
        TabView(selection: $manager.selectedTab) {
            NavigationStack {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    ActivityView(date: context.date)
                }
            }
                .tabItem { Label("作業", systemImage: "pencil") }.tag(0)
            NavigationStack { ResultView() }
                .tabItem { Label("記録", systemImage: "chart.bar.fill") }.tag(1)
            NavigationStack { SettingView() }
                .tabItem { Label("設定", systemImage: "gearshape") }.tag(2)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if let error = manager.storageError {
                VStack(alignment: .leading, spacing: 8) {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.callout)
                    if manager.storageAvailable {
                        Button("保存を再試行", action: manager.retrySaving)
                            .buttonStyle(.bordered)
                    }
                }
                .padding().frame(maxWidth: .infinity, alignment: .leading)
                .background(.orange.opacity(0.15))
            }
        }
        .task {
            while !Task.isCancelled {
                manager.tick()
                do { try await Task.sleep(for: .milliseconds(250)) }
                catch { return }
            }
        }
    }
}

private struct ActivityView: View {
    @EnvironmentObject private var manager: TimeManager
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @ScaledMetric(relativeTo: .largeTitle) private var clockSize = 56
    @State private var recordedSessionID: UUID?
    let date: Date

    private var isRest: Bool { manager.session.mode == .rest }
    private var studySeconds: Double { manager.session.studySeconds(at: date) }
    private var restSeconds: Double { manager.session.restSeconds(at: date) }
    private var restProgress: Double {
        min(1, max(0, restSeconds / max(1, manager.session.restDuration)))
    }
    private var workProgress: Double {
        min(1, manager.session.workBlockSeconds(at: date) / manager.settings.workDuration)
    }
    private var workGoalReached: Bool { workProgress >= 1 }
    private var suggestsBreak: Bool { !isRest && manager.session.isActive && workGoalReached }
    private var animates: Bool { !reduceMotion && scenePhase == .active && manager.selectedTab == 0 }
    private var isCounting: Bool { manager.session.status == .running && !manager.session.studySuspendedInBackground }
    private var color: Color { isRest ? Color("RestAccent") : .accentColor }
    private var showsControlsInline: Bool {
        dynamicTypeSize.isAccessibilitySize || (horizontalSizeClass == .regular && verticalSizeClass == .regular)
    }
    private var buttonColor: Color {
        isRest ? Color(red: 0.60, green: 0.27, blue: 0.04)
            : Color(red: 0.086, green: 0.424, blue: 0.365)
    }
    private var showsRecordingConfirmation: Bool {
        guard let recordedSessionID, !manager.session.isActive else { return false }
        return manager.archive.records.first?.id == recordedSessionID
    }
    private var stateTitle: String {
        if showsRecordingConfirmation { return "記録しました" }
        if manager.restDidFinish { return "休憩終了" }
        switch manager.session.status {
        case .idle: return "待機中"
        case .paused: return "一時停止中"
        case .running: return isRest ? "休憩中" : "作業中"
        }
    }
    private var statusColor: Color { manager.restDidFinish ? Color("RestAccent") : color }
    private var primaryTitle: String {
        if manager.session.status == .running { return "一時停止" }
        if manager.session.status == .idle { return "開始" }
        return "再開"
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 16) {
                    timerCard

                    if showsControlsInline { controls }

                    metrics
                    if let error = manager.notificationError {
                        Label(error, systemImage: "bell.slash").font(.footnote).foregroundStyle(.secondary)
                    } else if isRest && manager.settings.notificationsOn && manager.notificationStatus == .denied {
                        Link(destination: URL(string: UIApplication.openSettingsURLString)!) {
                            Label("通知オフ", systemImage: "bell.slash")
                        }
                        .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: 560)
                .padding(.horizontal, 20).padding(.vertical, 24)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height,
                       alignment: dynamicTypeSize.isAccessibilitySize ? .top : .center)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !showsControlsInline {
                controls.frame(maxWidth: 560).padding(16).frame(maxWidth: .infinity)
                    .background(.bar)
            }
        }
        .background(StudyAppearance.canvas)
        .navigationTitle("作業")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var metrics: some View {
        let columns = dynamicTypeSize >= .xxLarge ? [GridItem(.flexible())]
            : [GridItem(.flexible(), spacing: 12), GridItem(.flexible())]
        return LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
            MetricCard(title: isRest ? "今回の作業" : "休憩時間",
                       value: StudyTimeText.duration(isRest ? studySeconds : manager.settings.restDuration),
                       symbol: isRest ? "pencil" : "cup.and.saucer")
            MetricCard(title: "累計", value: StudyTimeText.duration(manager.archive.totalStudySeconds), symbol: "chart.bar")
        }
    }

    private var timerCard: some View {
        VStack(spacing: 12) {
            statusBadge

            Group {
                if isRest {
                    restTimer.transition(.opacity)
                } else {
                    workTimer.transition(.opacity)
                }
            }
            .animation(animates ? TimerMotion.changeMode : nil, value: isRest)
        }
        .padding(20).frame(maxWidth: .infinity)
        .background { timerSurface }
    }

    private var statusBadge: some View {
        let showsCheckmark = showsRecordingConfirmation || manager.restDidFinish
        return HStack(spacing: 5) {
            if showsCheckmark {
                Image(systemName: "checkmark")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 36, height: 30)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
                    .accessibilityHidden(true)
            } else {
                TimerStatusIcon(mode: manager.session.isActive ? manager.session.mode : nil,
                                color: statusColor, animates: animates && isCounting)
                    .transition(.opacity)
            }
            Text(stateTitle)
                .contentTransition(.opacity)
                .accessibilityIdentifier("timerState")
        }
        .font(.subheadline.weight(.medium)).foregroundStyle(statusColor)
        .padding(.leading, 5).padding(.trailing, 12).padding(.vertical, 3)
        .background(statusColor.opacity(0.075), in: Capsule())
        .overlay { Capsule().strokeBorder(statusColor.opacity(0.16), lineWidth: 0.8) }
        .animation(animates ? (showsCheckmark ? TimerMotion.reveal : TimerMotion.selection) : nil, value: stateTitle)
    }

    private var timerSurface: some View {
        let shape = RoundedRectangle(cornerRadius: 30, style: .continuous)
        return shape.fill(StudyAppearance.surface)
            .overlay {
                shape.fill(RadialGradient(colors: [color.opacity(0.105), .clear], center: .topLeading,
                                          startRadius: 12, endRadius: 445))
            }
            .overlay { shape.strokeBorder(StudyAppearance.rule, lineWidth: 0.8) }
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.19 : 0.05), radius: 17, y: 8)
            .animation(animates ? TimerMotion.changeMode : nil, value: isRest)
    }

    private var clockValue: some View {
        Text(StudyTimeText.clock(isRest ? restSeconds : studySeconds, roundingUp: isRest))
            .font(.system(size: clockSize, weight: .regular))
            .tracking(-0.75)
            .monospacedDigit().minimumScaleFactor(0.2).lineLimit(1)
            .contentTransition(.numericText())
            .accessibilityIdentifier("timerValue")
            .accessibilityLabel(isRest ? "休憩の残り時間" : "今回の作業時間")
            .accessibilityValue(StudyTimeText.duration(isRest ? ceil(restSeconds) : studySeconds))
    }

    private var restTimer: some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: 264)
            .overlay {
                ZStack {
                    if manager.settings.progressBarOn {
                        RestTimerDial(progress: restProgress, color: Color("RestAccent"), animates: animates)
                            .transition(.opacity)
                    }
                }
                .animation(animates ? TimerMotion.changeMode : nil, value: isRest)
            }
            .overlay {
                clockValue
                    .overlay(alignment: .top) {
                        Text("残り時間")
                            .font(.subheadline).foregroundStyle(.secondary)
                            .alignmentGuide(.top) { $0.height + 9 }
                            .accessibilityHidden(true)
                    }
                    .padding(.horizontal, 24)
            }
    }

    private var workTimer: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                Text("作業時間").font(.subheadline).foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                WorkHourglass(progress: workProgress, animates: animates && isCounting && !workGoalReached,
                              color: .accentColor, width: 22)
                if workGoalReached {
                    completionBadge.transition(.opacity)
                }
            }
            .animation(animates ? TimerMotion.reveal : nil, value: workGoalReached)
            clockValue
        }
        .padding(.top, 8).padding(.bottom, 12)
    }

    private var completionBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark").font(.caption2.weight(.semibold))
            Text("complete!!").font(.caption.weight(.medium))
        }
        .foregroundStyle(Color.accentColor)
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Color.accentColor.opacity(0.08), in: Capsule())
        .overlay { Capsule().strokeBorder(Color.accentColor.opacity(0.20), lineWidth: 0.8) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("作業時間の目安に達しました")
        .accessibilityIdentifier("workGoalComplete")
    }

    private var controls: some View {
        VStack(spacing: 12) {
            Button(action: manager.toggleRunning) {
                Label(primaryTitle, systemImage: manager.session.status == .running ? "pause.fill" : "play.fill")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent).tint(buttonColor).controlSize(.large)
            .foregroundStyle(.white).accessibilityIdentifier("toggleTimer")
            if manager.session.isActive {
                let layout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
                layout {
                    Button(action: manager.switchMode) {
                        Label(isRest ? "作業に戻る" : "休憩", systemImage: isRest ? "pencil" : "cup.and.saucer")
                            .frame(maxWidth: .infinity).padding(.vertical, 4)
                    }
                    .tint(color)
                    .overlay {
                        if suggestsBreak {
                            BreakButtonCue(color: color, animates: animates)
                        }
                    }
                    .accessibilityHint(suggestsBreak ? "作業時間の目安に達しました" : "")
                    .accessibilityIdentifier("switchMode")
                    Button(action: finish) {
                        Text("終了して記録").frame(maxWidth: .infinity).padding(.vertical, 4)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(red: 0.68, green: 0.13, blue: 0.20))
                    .foregroundStyle(.white).accessibilityIdentifier("finishSession")
                }
                .font(.subheadline.weight(.semibold)).buttonStyle(.bordered).controlSize(.large)
            }
        }
        .disabled(!manager.storageAvailable)
    }

    private func finish() {
        let sessionID = manager.session.id
        manager.finish()
        guard manager.storageError == nil, manager.archive.records.first?.id == sessionID else { return }
        recordedSessionID = sessionID
        AccessibilityNotification.Announcement("記録しました").post()
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title3.weight(.medium)).monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
        .background(StudyAppearance.surface, in: RoundedRectangle(cornerRadius: 18))
        .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(StudyAppearance.rule, lineWidth: 0.8) }
        .accessibilityElement(children: .combine)
    }
}

#Preview { MainView().environmentObject(TimeManager()) }
