import Foundation

enum FindingCategory: String {
    case color = "Color"
    case spacing = "Spacing"
}

enum FindingSeverity: String {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
}

enum FindingConfidence: String {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
}

struct VisualFindingLocation: Equatable {
    let normalizedRect: CGRect
    let anchorPoint: CGPoint
    let confidence: FindingConfidence

    static func point(x: CGFloat, y: CGFloat, confidence: FindingConfidence) -> VisualFindingLocation {
        VisualFindingLocation(
            normalizedRect: CGRect(x: x, y: y, width: 0.001, height: 0.001),
            anchorPoint: CGPoint(x: x, y: y),
            confidence: confidence
        )
    }
}

struct VisualFinding: Equatable {
    let category: FindingCategory
    let severity: FindingSeverity
    let confidence: FindingConfidence
    let affectedArea: String
    let observedDifference: String
    let suggestedInvestigation: String
    let appColorHex: String?
    let figmaColorHex: String?
    let location: VisualFindingLocation?

    init(
        category: FindingCategory,
        severity: FindingSeverity,
        confidence: FindingConfidence,
        affectedArea: String,
        observedDifference: String,
        suggestedInvestigation: String,
        appColorHex: String?,
        figmaColorHex: String?,
        location: VisualFindingLocation? = nil
    ) {
        self.category = category
        self.severity = severity
        self.confidence = confidence
        self.affectedArea = affectedArea
        self.observedDifference = observedDifference
        self.suggestedInvestigation = suggestedInvestigation
        self.appColorHex = appColorHex
        self.figmaColorHex = figmaColorHex
        self.location = location
    }
}
