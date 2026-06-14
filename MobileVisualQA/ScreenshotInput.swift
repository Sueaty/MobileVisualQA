import AppKit
import Foundation

struct ScreenshotInput: Equatable {
    let role: ScreenshotRole
    let sourceURL: URL
    let filename: String
    let image: NSImage
    let pixelSize: CGSize

    var aspectRatio: Double {
        guard pixelSize.height > 0 else { return 0 }
        return pixelSize.width / pixelSize.height
    }

    var dimensionsText: String {
        "\(Int(pixelSize.width)) x \(Int(pixelSize.height)) px"
    }

    var aspectRatioText: String {
        guard aspectRatio > 0 else { return "Unknown ratio" }
        return String(format: "%.3f:1", aspectRatio)
    }

    static func == (lhs: ScreenshotInput, rhs: ScreenshotInput) -> Bool {
        lhs.role == rhs.role &&
            lhs.sourceURL == rhs.sourceURL &&
            lhs.filename == rhs.filename &&
            lhs.pixelSize == rhs.pixelSize
    }
}
