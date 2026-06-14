import AppKit
import Foundation

enum ImageNormalizationMode: String, CaseIterable, Identifiable {
    case fitFigmaToApp
    case fitAppToFigma

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fitFigmaToApp:
            return "Figma를 앱 크기에 맞춤"
        case .fitAppToFigma:
            return "앱을 Figma 크기에 맞춤"
        }
    }

    var reportDescription: String {
        switch self {
        case .fitFigmaToApp:
            return "Figma 기준 이미지를 앱 스크린샷 크기로 정규화"
        case .fitAppToFigma:
            return "앱 스크린샷을 Figma 기준 이미지 크기로 정규화"
        }
    }
}

struct NormalizedImagePair {
    let appImage: NSImage
    let figmaImage: NSImage
    let appPixelSize: CGSize
    let figmaPixelSize: CGSize
    let didScale: Bool
}

struct ImageNormalizer {
    func normalize(
        appScreenshot: ScreenshotInput,
        figmaScreenshot: ScreenshotInput,
        mode: ImageNormalizationMode
    ) -> NormalizedImagePair? {
        switch mode {
        case .fitFigmaToApp:
            let normalizedFigma = resizedImage(figmaScreenshot.image, to: appScreenshot.pixelSize)
            return normalizedFigma.map {
                NormalizedImagePair(
                    appImage: appScreenshot.image,
                    figmaImage: $0,
                    appPixelSize: appScreenshot.pixelSize,
                    figmaPixelSize: appScreenshot.pixelSize,
                    didScale: appScreenshot.pixelSize != figmaScreenshot.pixelSize
                )
            }
        case .fitAppToFigma:
            let normalizedApp = resizedImage(appScreenshot.image, to: figmaScreenshot.pixelSize)
            return normalizedApp.map {
                NormalizedImagePair(
                    appImage: $0,
                    figmaImage: figmaScreenshot.image,
                    appPixelSize: figmaScreenshot.pixelSize,
                    figmaPixelSize: figmaScreenshot.pixelSize,
                    didScale: appScreenshot.pixelSize != figmaScreenshot.pixelSize
                )
            }
        }
    }

    private func resizedImage(_ image: NSImage, to pixelSize: CGSize) -> NSImage? {
        let width = max(1, Int(pixelSize.width.rounded()))
        let height = max(1, Int(pixelSize.height.rounded()))

        guard let source = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
              let context = CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              )
        else {
            return nil
        }

        context.interpolationQuality = .high
        context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))

        guard let output = context.makeImage() else {
            return nil
        }

        let representation = NSBitmapImageRep(cgImage: output)
        let result = NSImage(size: CGSize(width: width, height: height))
        result.addRepresentation(representation)
        return result
    }
}
