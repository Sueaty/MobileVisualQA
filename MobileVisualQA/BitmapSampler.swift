import AppKit
import Foundation

struct BitmapSampler {
    struct RGBColor: Equatable {
        let red: Double
        let green: Double
        let blue: Double

        var brightness: Double {
            0.299 * red + 0.587 * green + 0.114 * blue
        }

        var hexString: String {
            let r = max(0, min(255, Int(red.rounded())))
            let g = max(0, min(255, Int(green.rounded())))
            let b = max(0, min(255, Int(blue.rounded())))
            return String(format: "#%02X%02X%02X", r, g, b)
        }

        func distance(to other: RGBColor) -> Double {
            let redDelta = red - other.red
            let greenDelta = green - other.green
            let blueDelta = blue - other.blue
            return sqrt(redDelta * redDelta + greenDelta * greenDelta + blueDelta * blueDelta)
        }
    }

    let bitmap: NSBitmapImageRep

    var width: Int {
        bitmap.pixelsWide
    }

    var height: Int {
        bitmap.pixelsHigh
    }

    init?(image: NSImage) {
        if let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            bitmap = NSBitmapImageRep(cgImage: cgImage)
            return
        }

        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData)
        else {
            return nil
        }

        self.bitmap = bitmap
    }

    func colorAt(x: Int, y: Int) -> RGBColor? {
        let clampedX = max(0, min(width - 1, x))
        let clampedY = max(0, min(height - 1, y))
        guard let color = bitmap.colorAt(x: clampedX, y: clampedY)?.usingColorSpace(.deviceRGB) else {
            return nil
        }

        return RGBColor(
            red: Double(color.redComponent) * 255,
            green: Double(color.greenComponent) * 255,
            blue: Double(color.blueComponent) * 255
        )
    }

    func averageColor(in relativeRect: CGRect, targetCount: Int = 7) -> RGBColor? {
        guard width > 0, height > 0 else {
            return nil
        }

        let minX = max(0, min(width - 1, Int((relativeRect.minX * CGFloat(width)).rounded(.down))))
        let maxX = max(minX, min(width - 1, Int((relativeRect.maxX * CGFloat(width)).rounded(.up))))
        let minY = max(0, min(height - 1, Int((relativeRect.minY * CGFloat(height)).rounded(.down))))
        let maxY = max(minY, min(height - 1, Int((relativeRect.maxY * CGFloat(height)).rounded(.up))))

        let xSamples = samplePositions(from: minX, through: maxX, targetCount: targetCount)
        let ySamples = samplePositions(from: minY, through: maxY, targetCount: targetCount)

        var redTotal = 0.0
        var greenTotal = 0.0
        var blueTotal = 0.0
        var sampleCount = 0.0

        for y in ySamples {
            for x in xSamples {
                guard let color = colorAt(x: x, y: y) else {
                    continue
                }

                redTotal += color.red
                greenTotal += color.green
                blueTotal += color.blue
                sampleCount += 1
            }
        }

        guard sampleCount > 0 else {
            return nil
        }

        return RGBColor(
            red: redTotal / sampleCount,
            green: greenTotal / sampleCount,
            blue: blueTotal / sampleCount
        )
    }

    private func samplePositions(from start: Int, through end: Int, targetCount: Int) -> [Int] {
        guard end > start, targetCount > 1 else {
            return [start]
        }

        let step = Double(end - start) / Double(targetCount - 1)
        return (0..<targetCount).map { index in
            max(start, min(end, Int((Double(start) + Double(index) * step).rounded())))
        }
    }
}
