import Foundation

enum ScreenshotRole: String, CaseIterable, Identifiable {
    case app
    case figma

    var id: String { rawValue }

    var title: String {
        switch self {
        case .app:
            "App Screenshot"
        case .figma:
            "Figma Screenshot"
        }
    }

    var placeholder: String {
        switch self {
        case .app:
            "Drop the implemented app screenshot here"
        case .figma:
            "Drop the Figma frame export here"
        }
    }
}
