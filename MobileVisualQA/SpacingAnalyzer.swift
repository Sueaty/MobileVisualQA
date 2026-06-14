import AppKit
import Foundation

struct SpacingAnalyzer {
    private struct VisualBounds {
        let rect: CGRect
        let imageSize: CGSize

        var leftMargin: Double {
            rect.minX
        }

        var topMargin: Double {
            rect.minY
        }

        var rightMargin: Double {
            imageSize.width - rect.maxX
        }

        var bottomMargin: Double {
            imageSize.height - rect.maxY
        }

        var centerX: Double {
            rect.midX
        }

        var centerY: Double {
            rect.midY
        }
    }

    func analyze(appImage: NSImage, figmaImage: NSImage) -> [VisualFinding] {
        guard let appSampler = BitmapSampler(image: appImage),
              let figmaSampler = BitmapSampler(image: figmaImage),
              let appBounds = visualBounds(in: appSampler),
              let figmaBounds = visualBounds(in: figmaSampler)
        else {
            return []
        }

        var findings: [VisualFinding] = []
        addMarginFinding(
            label: "top margin",
            appValue: appBounds.topMargin,
            figmaValue: figmaBounds.topMargin,
            imageHeight: appBounds.imageSize.height,
            location: location(for: "top margin", in: figmaBounds),
            findings: &findings
        )
        addMarginFinding(
            label: "left padding",
            appValue: appBounds.leftMargin,
            figmaValue: figmaBounds.leftMargin,
            imageHeight: appBounds.imageSize.height,
            location: location(for: "left padding", in: figmaBounds),
            findings: &findings
        )
        addMarginFinding(
            label: "right padding",
            appValue: appBounds.rightMargin,
            figmaValue: figmaBounds.rightMargin,
            imageHeight: appBounds.imageSize.height,
            location: location(for: "right padding", in: figmaBounds),
            findings: &findings
        )
        addMarginFinding(
            label: "bottom margin",
            appValue: appBounds.bottomMargin,
            figmaValue: figmaBounds.bottomMargin,
            imageHeight: appBounds.imageSize.height,
            location: location(for: "bottom margin", in: figmaBounds),
            findings: &findings
        )
        addAlignmentFinding(
            label: "horizontal alignment",
            appValue: appBounds.centerX,
            figmaValue: figmaBounds.centerX,
            location: location(for: "horizontal alignment", in: figmaBounds),
            findings: &findings
        )
        addAlignmentFinding(
            label: "vertical alignment",
            appValue: appBounds.centerY,
            figmaValue: figmaBounds.centerY,
            location: location(for: "vertical alignment", in: figmaBounds),
            findings: &findings
        )

        return findings.sorted { lhs, rhs in
            severityRank(lhs.severity) > severityRank(rhs.severity)
        }
    }

    private func visualBounds(in sampler: BitmapSampler) -> VisualBounds? {
        guard sampler.width > 4, sampler.height > 4 else {
            return nil
        }

        let step = max(1, min(sampler.width, sampler.height) / 120)
        let threshold = 12.0
        var minX = sampler.width
        var minY = sampler.height
        var maxX = 0
        var maxY = 0
        var edgePixelCount = 0

        for y in stride(from: 0, to: sampler.height - step, by: step) {
            for x in stride(from: 0, to: sampler.width - step, by: step) {
                guard let color = sampler.colorAt(x: x, y: y),
                      let right = sampler.colorAt(x: x + step, y: y),
                      let down = sampler.colorAt(x: x, y: y + step)
                else {
                    continue
                }

                let horizontalEdge = abs(color.brightness - right.brightness)
                let verticalEdge = abs(color.brightness - down.brightness)
                guard max(horizontalEdge, verticalEdge) >= threshold else {
                    continue
                }

                minX = min(minX, x)
                minY = min(minY, y)
                maxX = max(maxX, x + step)
                maxY = max(maxY, y + step)
                edgePixelCount += 1
            }
        }

        guard edgePixelCount >= 8, minX < maxX, minY < maxY else {
            return nil
        }

        let rect = CGRect(
            x: minX,
            y: minY,
            width: maxX - minX,
            height: maxY - minY
        )

        return VisualBounds(
            rect: rect,
            imageSize: CGSize(width: sampler.width, height: sampler.height)
        )
    }

    private func addMarginFinding(
        label: String,
        appValue: Double,
        figmaValue: Double,
        imageHeight: Double,
        location: VisualFindingLocation?,
        findings: inout [VisualFinding]
    ) {
        let delta = appValue - figmaValue
        let absoluteDelta = abs(delta)
        guard absoluteDelta >= Self.minimumSpacingDelta else {
            return
        }

        let direction = delta > 0 ? "더 큽니다" : "더 작습니다"
        findings.append(
            VisualFinding(
                category: .spacing,
                severity: severity(for: absoluteDelta),
                confidence: confidence(for: absoluteDelta, imageHeight: imageHeight),
                affectedArea: label,
                observedDifference: "앱의 \(label)은 Figma보다 약 \(Int(absoluteDelta.rounded())) px \(direction).",
                suggestedInvestigation: "\(label)의 constraints, padding constants, safe-area handling, container alignment를 확인하세요.",
                appColorHex: nil,
                figmaColorHex: nil,
                location: location
            )
        )
    }

    private func addAlignmentFinding(
        label: String,
        appValue: Double,
        figmaValue: Double,
        location: VisualFindingLocation?,
        findings: inout [VisualFinding]
    ) {
        let delta = appValue - figmaValue
        let absoluteDelta = abs(delta)
        guard absoluteDelta >= Self.minimumSpacingDelta else {
            return
        }

        let direction = delta > 0 ? "양의 방향" : "음의 방향"
        findings.append(
            VisualFinding(
                category: .spacing,
                severity: severity(for: absoluteDelta),
                confidence: .medium,
                affectedArea: label,
                observedDifference: "주요 visual bounds에서 약 \(Int(absoluteDelta.rounded())) px의 \(direction) \(label) offset이 감지되었습니다.",
                suggestedInvestigation: "parent alignment, fixed offsets, stack spacing, conditional layout branches를 확인하세요.",
                appColorHex: nil,
                figmaColorHex: nil,
                location: location
            )
        )
    }

    private func location(for label: String, in bounds: VisualBounds) -> VisualFindingLocation {
        let rect = normalized(bounds.rect, in: bounds.imageSize)
        let anchor: CGPoint

        switch label {
        case "top margin":
            anchor = CGPoint(x: rect.midX, y: max(0.04, rect.minY * 0.5))
        case "left padding":
            anchor = CGPoint(x: max(0.04, rect.minX * 0.5), y: rect.midY)
        case "right padding":
            anchor = CGPoint(x: min(0.96, rect.maxX + ((1 - rect.maxX) * 0.5)), y: rect.midY)
        case "bottom margin":
            anchor = CGPoint(x: rect.midX, y: min(0.96, rect.maxY + ((1 - rect.maxY) * 0.5)))
        case "horizontal alignment", "vertical alignment":
            anchor = CGPoint(x: rect.midX, y: rect.midY)
        default:
            anchor = CGPoint(x: rect.midX, y: rect.midY)
        }

        return VisualFindingLocation(
            normalizedRect: rect,
            anchorPoint: anchor,
            confidence: .medium
        )
    }

    private func normalized(_ rect: CGRect, in imageSize: CGSize) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0 else {
            return CGRect(x: 0.5, y: 0.5, width: 0.001, height: 0.001)
        }

        return CGRect(
            x: rect.minX / imageSize.width,
            y: rect.minY / imageSize.height,
            width: rect.width / imageSize.width,
            height: rect.height / imageSize.height
        )
    }

    private func severity(for delta: Double) -> FindingSeverity {
        if delta >= 28 {
            return .high
        }

        if delta >= 14 {
            return .medium
        }

        return .low
    }

    private func confidence(for delta: Double, imageHeight: Double) -> FindingConfidence {
        if delta >= 28 && imageHeight > 0 {
            return .high
        }

        if delta >= 14 {
            return .medium
        }

        return .low
    }

    private func severityRank(_ severity: FindingSeverity) -> Int {
        switch severity {
        case .low:
            return 1
        case .medium:
            return 2
        case .high:
            return 3
        }
    }

    private static let minimumSpacingDelta = 6.0
}
