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
                .tabItem { Label("学習", systemImage: "timer") }.tag(0)
            NavigationStack { ResultView() }
                .tabItem { Label("記録", systemImage: "chart.bar.fill") }.tag(1)
            NavigationStack { GuydeView() }
                .tabItem { Label("ガイド", systemImage: "book.closed") }.tag(2)
            NavigationStack { SettingView() }
                .tabItem { Label("設定", systemImage: "gearshape") }.tag(3)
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
    @ScaledMetric(relativeTo: .largeTitle) private var clockSize = 54
    let date: Date

    private var isRest: Bool { manager.session.mode == .rest }
    private var studySeconds: Double { manager.session.studySeconds(at: date) }
    private var restSeconds: Double { manager.session.restSeconds(at: date) }
    private var restProgress: Double {
        min(1, max(0, restSeconds / max(1, manager.session.restDuration)))
    }
    private var color: Color { isRest ? Color("RestAccent") : .accentColor }
    private var buttonColor: Color {
        isRest ? Color(red: 0.60, green: 0.27, blue: 0.04)
            : Color(red: 0.086, green: 0.424, blue: 0.365)
    }
    private var stateTitle: String {
        if manager.restDidFinish { return "休憩が終わりました" }
        switch manager.session.status {
        case .idle: return "準備できました"
        case .paused: return "一時停止中"
        case .running: return isRest ? "休憩中" : "学習中"
        }
    }
    private var primaryTitle: String {
        if manager.session.status == .running { return "一時停止" }
        if manager.session.status == .idle { return "学習を始める" }
        return isRest ? "休憩を再開" : "学習を再開"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("少しずつ、続けよう。")
                        .font(.title2.bold())
                    Text(manager.restDidFinish ? "準備ができたら、また始めましょう。" : "学習も休憩も、自分のペースで。")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 18) {
                    Label(stateTitle, systemImage: isRest ? "cup.and.saucer.fill" : "leaf.fill")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(color)
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(color.opacity(0.1), in: Capsule())
                        .accessibilityIdentifier("timerState")
                    ZStack {
                        if isRest && manager.settings.progressBarOn {
                            Circle().stroke(color.opacity(0.12), lineWidth: 8)
                            Circle().trim(from: 0, to: restProgress)
                                .stroke(color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        VStack(spacing: 10) {
                            Text(isRest ? "休憩の残り時間" : "今回の学習時間")
                                .font(.subheadline).foregroundStyle(.secondary)
                            Text(StudyTimeText.clock(isRest ? restSeconds : studySeconds,
                                                     roundingUp: isRest))
                                .font(.system(size: clockSize, weight: .medium, design: .rounded))
                                .monospacedDigit().minimumScaleFactor(0.2).lineLimit(1)
                                .contentTransition(.numericText())
                                .accessibilityIdentifier("timerValue")
                                .accessibilityLabel(isRest ? "休憩の残り時間" : "今回の学習時間")
                                .accessibilityValue(StudyTimeText.duration(isRest ? ceil(restSeconds) : studySeconds))
                        }
                        .padding(22)
                    }
                    .frame(maxWidth: 260).aspectRatio(1, contentMode: .fit)
                    Text(isRest ? "休憩が終わったら、学習を再開しましょう。" : "ひと息つきたいときは、休憩ボタンを。")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                .padding(20).frame(maxWidth: .infinity)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 28))

                if dynamicTypeSize.isAccessibilitySize { controls }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 12)], spacing: 12) {
                    MetricCard(title: isRest ? "今回の学習" : "休憩の設定", value: isRest
                               ? StudyTimeText.duration(studySeconds)
                               : StudyTimeText.duration(manager.settings.restDuration), symbol: isRest ? "pencil" : "cup.and.saucer")
                    MetricCard(title: "これまでの学習", value: StudyTimeText.duration(manager.archive.totalStudySeconds), symbol: "chart.bar")
                }
                if let error = manager.notificationError {
                    Label(error, systemImage: "bell.slash").font(.footnote).foregroundStyle(.secondary)
                } else if isRest && manager.settings.notificationsOn && manager.notificationStatus == .denied {
                    Text("休憩終了を画面の外でも受け取るには、設定から通知を許可してください。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: 640).padding(20).frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !dynamicTypeSize.isAccessibilitySize {
                controls.frame(maxWidth: 640).padding(16).frame(maxWidth: .infinity)
                    .background(.bar)
            }
        }
        .navigationTitle("学習と休憩")
        .navigationBarTitleDisplayMode(.inline)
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
                        Label(isRest ? "学習に戻る" : "休憩する", systemImage: isRest ? "pencil" : "cup.and.saucer")
                            .frame(maxWidth: .infinity).padding(.vertical, 4)
                    }
                    .tint(color).accessibilityIdentifier("switchMode")
                    Button(action: manager.finish) {
                        Text("終了して記録").frame(maxWidth: .infinity).padding(.vertical, 4)
                    }
                    .tint(.secondary).accessibilityIdentifier("finishSession")
                }
                .font(.subheadline.weight(.semibold)).buttonStyle(.bordered).controlSize(.large)
            }
        }
        .disabled(!manager.storageAvailable)
    }
}

struct MetricCard: View {
    let title: String
    let value: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title3.weight(.semibold)).monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }
}

#Preview { MainView().environmentObject(TimeManager()) }
