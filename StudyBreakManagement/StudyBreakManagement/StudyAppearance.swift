import SwiftUI

enum StudyAppearance {
    static let canvas = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.07, green: 0.095, blue: 0.09, alpha: 1)
            : UIColor(red: 0.973, green: 0.966, blue: 0.948, alpha: 1)
    })

    static let surface = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.11, green: 0.137, blue: 0.125, alpha: 1)
            : UIColor(red: 1, green: 0.994, blue: 0.981, alpha: 1)
    })

    static let rule = Color(uiColor: .separator).opacity(0.42)
}

extension View {
    func studyListBackground() -> some View {
        scrollContentBackground(.hidden)
            .background(StudyAppearance.canvas)
    }

    func studyListRow() -> some View {
        listRowBackground(StudyAppearance.surface)
            .listRowSeparatorTint(StudyAppearance.rule)
    }
}
