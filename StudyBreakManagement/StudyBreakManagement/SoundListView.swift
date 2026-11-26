import SwiftUI

struct SoundListView: View {
    @EnvironmentObject private var manager: TimeManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        List {
            Section {
                ForEach(AlarmSound.all) { sound in
                    Button { manager.previewSound(sound) } label: {
                        HStack {
                            Label(sound.name, systemImage: "speaker.wave.2")
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "checkmark").foregroundStyle(.tint)
                                .opacity(manager.settings.soundID == sound.id ? 1 : 0)
                                .animation(reduceMotion ? nil : TimerMotion.selection, value: manager.settings.soundID)
                                .accessibilityHidden(true)
                        }
                    }
                    .accessibilityAddTraits(manager.settings.soundID == sound.id ? .isSelected : [])
                }
            }
            .studyListRow()
        }
        .studyListBackground()
        .navigationTitle("アプリ内の音")
    }
}
