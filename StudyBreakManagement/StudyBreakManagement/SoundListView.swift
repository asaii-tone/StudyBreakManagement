import SwiftUI

struct SoundListView: View {
    @EnvironmentObject private var manager: TimeManager

    var body: some View {
        List {
            Section {
                ForEach(AlarmSound.all) { sound in
                    Button { manager.previewSound(sound) } label: {
                        HStack {
                            Label(sound.name, systemImage: "speaker.wave.2")
                                .foregroundStyle(.primary)
                            Spacer()
                            if manager.settings.soundID == sound.id {
                                Image(systemName: "checkmark").foregroundStyle(.tint)
                            }
                        }
                    }
                    .accessibilityAddTraits(manager.settings.soundID == sound.id ? .isSelected : [])
                }
            }
        }
        .navigationTitle("アプリ内の音")
    }
}
