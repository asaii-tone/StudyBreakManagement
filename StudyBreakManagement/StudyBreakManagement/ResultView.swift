import SwiftUI

struct ResultView: View {
    @EnvironmentObject private var manager: TimeManager
    @State private var showsResetConfirmation = false

    var body: some View {
        List {
            Section("積み重ねた時間") {
                LabeledContent("これまでの学習", value: StudyTimeText.clock(manager.archive.totalStudySeconds))
                    .accessibilityIdentifier("totalStudyTime")
                LabeledContent("前回の学習", value: StudyTimeText.clock(manager.archive.previousStudySeconds))
                    .accessibilityIdentifier("previousStudyTime")
                if manager.session.isActive {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        LabeledContent("計測中の学習", value: StudyTimeText.clock(manager.session.studySeconds(at: context.date)))
                    }
                }
            }
            Section {
                if manager.archive.records.isEmpty {
                    ContentUnavailableView("これからの一歩を記録しよう", systemImage: "leaf",
                                           description: Text("学習画面で「終了して記録」を押すと、ここに学習記録が並びます。"))
                } else {
                    ForEach(manager.archive.records.prefix(30)) { record in
                        HStack(alignment: .top) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.teal).padding(.top, 3)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(record.endedAt.formatted(date: .abbreviated, time: .shortened))
                                    .font(.subheadline)
                                Text("休憩 \(record.breakCount)回").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 12)
                            Text(StudyTimeText.duration(record.studySeconds))
                                .font(.headline).monospacedDigit()
                        }
                        .padding(.vertical, 4).accessibilityElement(children: .combine)
                    }
                }
            } header: {
                Text("最近の学習 · \(min(30, manager.archive.records.count))件")
            } footer: {
                Text("日付別の記録はバージョン2.0から追加されます。以前の合計時間と前回の学習時間も引き継がれます。")
            }
            Section {
                Button("学習記録をリセット", role: .destructive) { showsResetConfirmation = true }
                    .disabled(manager.session.isActive || !manager.storageAvailable)
                    .accessibilityIdentifier("resetHistory")
            } footer: {
                if manager.session.isActive { Text("記録をリセットするには、先に計測を終了してください。") }
            }
        }
        .navigationTitle("学習の記録")
        .confirmationDialog("これまでの学習記録を削除しますか？", isPresented: $showsResetConfirmation,
                            titleVisibility: .visible) {
            Button("すべての学習記録を削除", role: .destructive, action: manager.resetHistory)
        } message: {
            Text("合計時間、前回の学習時間、日付別の記録が削除されます。この操作は取り消せません。設定は保持されます。")
        }
    }
}
