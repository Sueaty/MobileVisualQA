import AppKit
import Foundation

struct ColorAnalyzer {
    private struct SampleRegion {
        let name: String
        let likelyArea: String
        let rect: CGRect
    }

    func analyze(appImage: NSImage, figmaImage: NSImage) -> [VisualFinding] {
        guard let appBitmap = BitmapSampler(image: appImage),
              let figmaBitmap = BitmapSampler(image: figmaImage)
        else {
            return []
        }

        return Self.regions.compactMap { region -> VisualFinding? in
            guard let appColor = appBitmap.averageColor(in: region.rect),
                  let figmaColor = figmaBitmap.averageColor(in: region.rect)
            else {
                return nil
            }

            let delta = appColor.distance(to: figmaColor)
            guard delta >= Self.minimumReportableDelta else {
                return nil
            }

            let severity = severity(for: delta)
            let confidence = confidence(for: delta)
            let roundedDelta = Int(delta.rounded())

            return VisualFinding(
                category: .color,
                severity: severity,
                confidence: confidence,
                affectedArea: region.likelyArea,
                observedDifference: "\(region.name) 영역에서 앱은 \(appColor.hexString), Figma는 \(figmaColor.hexString)로 샘플링되었습니다. RGB 차이는 \(roundedDelta)입니다.",
                suggestedInvestigation: "\(region.likelyArea.lowercased())의 color token, opacity, asset tint, dark-mode variant를 확인하세요.",
                appColorHex: appColor.hexString,
                figmaColorHex: figmaColor.hexString,
                location: VisualFindingLocation(
                    normalizedRect: region.rect,
                    anchorPoint: CGPoint(x: region.rect.midX, y: region.rect.midY),
                    confidence: confidence
                )
            )
        }
        .sorted { lhs, rhs in
            severityRank(lhs.severity) > severityRank(rhs.severity)
        }
    }

    private func severity(for delta: Double) -> FindingSeverity {
        if delta >= 75 {
            return .high
        }

        if delta >= 35 {
            return .medium
        }

        return .low
    }

    private func confidence(for delta: Double) -> FindingConfidence {
        if delta >= 75 {
            return .high
        }

        if delta >= 25 {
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

    private static let minimumReportableDelta = 12.0

    private static let regions: [SampleRegion] = [
        SampleRegion(name: "좌상단", likelyArea: "상단 margin 또는 navigation background", rect: CGRect(x: 0.08, y: 0.06, width: 0.18, height: 0.12)),
        SampleRegion(name: "상단 중앙", likelyArea: "navigation title 또는 header surface", rect: CGRect(x: 0.41, y: 0.06, width: 0.18, height: 0.12)),
        SampleRegion(name: "우상단", likelyArea: "navigation action 또는 icon 영역", rect: CGRect(x: 0.74, y: 0.06, width: 0.18, height: 0.12)),
        SampleRegion(name: "중앙 좌측", likelyArea: "horizontal padding 또는 content surface", rect: CGRect(x: 0.08, y: 0.42, width: 0.18, height: 0.14)),
        SampleRegion(name: "중앙", likelyArea: "primary content, card, button 또는 text 영역", rect: CGRect(x: 0.41, y: 0.42, width: 0.18, height: 0.14)),
        SampleRegion(name: "중앙 우측", likelyArea: "오른쪽 content edge, border 또는 icon 영역", rect: CGRect(x: 0.74, y: 0.42, width: 0.18, height: 0.14)),
        SampleRegion(name: "좌하단", likelyArea: "bottom padding 또는 tab bar background", rect: CGRect(x: 0.08, y: 0.80, width: 0.18, height: 0.12)),
        SampleRegion(name: "하단 중앙", likelyArea: "bottom control, button 또는 tab item", rect: CGRect(x: 0.41, y: 0.80, width: 0.18, height: 0.12)),
        SampleRegion(name: "우하단", likelyArea: "bottom trailing icon 또는 surface", rect: CGRect(x: 0.74, y: 0.80, width: 0.18, height: 0.12))
    ]
}
