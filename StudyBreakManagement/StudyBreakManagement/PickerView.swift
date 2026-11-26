import SwiftUI

struct PickerView: View {
    @EnvironmentObject private var manager: TimeManager
    @Environment(\.dismiss) private var dismiss
    @State private var hours = 0
    @State private var minutes = 0
    @State private var seconds = 0
    let mode: SessionMode

    private var duration: Int { hours * 3600 + minutes * 60 + seconds }
    private var isRest: Bool { mode == .rest }
    private var title: String { isRest ? "休憩時間" : "作業時間の目安" }
    private var identifierPrefix: String { isRest ? "rest" : "work" }
    private var presets: [Int] { isRest ? [5, 10, 15, 20] : [25, 50, 60, 90] }
    private var durationKeyPath: WritableKeyPath<AppSettings, TimeInterval> {
        isRest ? \.restDuration : \.workDuration
    }

    var body: some View {
        Form {
            Section {
                Picker("時間", selection: $hours) {
                    ForEach(0..<24) { Text("\($0)時間").tag($0) }
                }
                .accessibilityIdentifier("\(identifierPrefix)Hours")
                Picker("分", selection: $minutes) {
                    ForEach(0..<60) { Text("\($0)分").tag($0) }
                }
                .accessibilityIdentifier("\(identifierPrefix)Minutes")
                Picker("秒", selection: $seconds) {
                    ForEach(0..<60) { Text("\($0)秒").tag($0) }
                }
                .accessibilityIdentifier("\(identifierPrefix)Seconds")
            } footer: {
                if !isRest { Text("砂時計の進み方と、休憩を案内するタイミングに反映します。") }
            }
            .studyListRow()
            Section("よく使う時間") {
                ForEach(presets, id: \.self) { value in
                    Button("\(value)分") {
                        hours = value / 60
                        minutes = value % 60
                        seconds = 0
                    }
                }
            }
            .studyListRow()
            Section {
                LabeledContent(isRest ? "設定する休憩時間" : "設定する目安", value: StudyTimeText.duration(Double(duration)))
                if duration == 0 {
                    Text("最短1秒")
                        .foregroundStyle(.red)
                }
            }
            .studyListRow()
        }
        .studyListBackground()
        .navigationTitle(title)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("保存") {
                    manager.setDuration(Double(duration), for: durationKeyPath)
                    dismiss()
                }
                .disabled(duration == 0)
                .accessibilityIdentifier(isRest ? "saveRestDuration" : "saveWorkDuration")
            }
        }
        .onAppear {
            let value = Int(manager.settings[keyPath: durationKeyPath])
            hours = value / 3600
            minutes = value / 60 % 60
            seconds = value % 60
        }
    }
}
