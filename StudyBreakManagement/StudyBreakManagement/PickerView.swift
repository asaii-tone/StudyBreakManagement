import SwiftUI

struct PickerView: View {
    @EnvironmentObject private var manager: TimeManager
    @Environment(\.dismiss) private var dismiss
    @State private var hours = 0
    @State private var minutes = 10
    @State private var seconds = 0
    private var duration: Int { hours * 3600 + minutes * 60 + seconds }

    var body: some View {
        Form {
            Section("休憩の長さ") {
                Picker("時間", selection: $hours) {
                    ForEach(0..<24) { Text("\($0)時間").tag($0) }
                }
                .accessibilityIdentifier("restHours")
                Picker("分", selection: $minutes) {
                    ForEach(0..<60) { Text("\($0)分").tag($0) }
                }
                .accessibilityIdentifier("restMinutes")
                Picker("秒", selection: $seconds) {
                    ForEach(0..<60) { Text("\($0)秒").tag($0) }
                }
                .accessibilityIdentifier("restSeconds")
            }
            Section("よく使う時間") {
                ForEach([5, 10, 15, 20], id: \.self) { value in
                    Button("\(value)分") { hours = 0; minutes = value; seconds = 0 }
                }
            }
            Section {
                LabeledContent("設定する休憩時間", value: StudyTimeText.duration(Double(duration)))
                if duration == 0 {
                    Text("1秒以上の時間を選んでください。")
                        .foregroundStyle(.red)
                }
            } footer: { Text("計測中の休憩には影響せず、次の休憩から反映されます。") }
        }
        .navigationTitle("休憩時間")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("保存") {
                    manager.setRestDuration(Double(duration))
                    dismiss()
                }
                .disabled(duration == 0).accessibilityIdentifier("saveRestDuration")
            }
        }
        .onAppear {
            let value = Int(manager.settings.restDuration)
            hours = value / 3600
            minutes = value / 60 % 60
            seconds = value % 60
        }
    }
}
