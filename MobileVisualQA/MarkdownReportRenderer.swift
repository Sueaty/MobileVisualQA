import Foundation

struct MarkdownReportRenderer {
    func render(
        appScreenshot: ScreenshotInput,
        figmaScreenshot: ScreenshotInput,
        colorFindings: [VisualFinding],
        spacingFindings: [VisualFinding],
        normalizationMode: ImageNormalizationMode? = nil
    ) -> String {
        let allFindings = spacingFindings + colorFindings
        let highCount = allFindings.filter { $0.severity == .high }.count
        let mediumCount = allFindings.filter { $0.severity == .medium }.count
        let lowCount = allFindings.filter { $0.severity == .low }.count
        let lowConfidenceCount = allFindings.filter { $0.confidence == .low }.count
        let summary = summaryText(highCount: highCount, mediumCount: mediumCount, lowCount: lowCount)

        var lines: [String] = [
            "# Visual QA 리포트",
            "",
            "## 요약",
            summary,
            "",
            "- **앱 스크린샷:** `\(appScreenshot.filename)` (\(appScreenshot.dimensionsText), \(appScreenshot.aspectRatioText))",
            "- **Figma 기준 이미지:** `\(figmaScreenshot.filename)` (\(figmaScreenshot.dimensionsText), \(figmaScreenshot.aspectRatioText))",
            "- **발견 항목:** 총 \(allFindings.count)개: 높음 \(highCount)개, 중간 \(mediumCount)개, 낮음 \(lowCount)개",
            ""
        ]

        if appScreenshot.pixelSize != figmaScreenshot.pixelSize {
            let normalizationText = normalizationMode?.reportDescription ?? "선택된 정규화 모드"
            lines.append("> 신뢰도 참고: 이미지 크기가 달라 분석 전에 \(normalizationText)했습니다. Scaling 때문에 신뢰도가 낮아질 수 있습니다.")
            lines.append("")
        }

        lines.append("## 간격 발견 항목")
        lines.append("")

        if spacingFindings.isEmpty {
            lines.append("현재 threshold를 넘는 큰 spacing 차이는 감지되지 않았습니다.")
        } else {
            lines.append(contentsOf: findingLines(for: spacingFindings, includeColors: false))
        }

        lines.append("")
        lines.append("## 색상 발견 항목")
        lines.append("")

        if colorFindings.isEmpty {
            lines.append("현재 threshold를 넘는 의미 있는 색상 차이는 감지되지 않았습니다.")
        } else {
            lines.append(contentsOf: findingLines(for: colorFindings, includeColors: true))
        }

        lines.append("## 다음 조치")
        if highCount > 0 || mediumCount > 0 {
            lines.append("- 높음/중간 심각도 항목을 먼저 확인하세요. 특히 화면 전체에 영향을 줄 수 있는 spacing shift부터 점검하세요.")
        } else {
            lines.append("- 높음 또는 중간 심각도의 deterministic finding은 감지되지 않았습니다. 승인 전에 화면을 수동으로 한 번 더 확인하세요.")
        }
        lines.append("- 샘플링된 색상을 기준으로 token, opacity, tint, dark-mode variant를 확인하세요.")
        lines.append("- 낮은 신뢰도 항목은 pixel-perfect 실패가 아니라 검토 방향을 제시하는 신호로 다루세요.")
        lines.append("")
        lines.append("## 한계")
        lines.append("- Spacing 분석은 edge 기반 구조 추정을 사용하므로 nested component gap이나 text baseline을 놓칠 수 있습니다.")
        lines.append("- Color 분석은 고정된 상대 영역을 샘플링하므로 작은 icon, 얇은 border, gradient, anti-aliased text를 놓칠 수 있습니다.")
        lines.append("- 이 리포트는 deterministic local 분석 결과입니다. OCR, typography check, semantic icon matching, AI explanation은 포함하지 않습니다.")
        if lowConfidenceCount > 0 {
            lines.append("- \(lowConfidenceCount)개 항목은 신뢰도가 낮으므로 화면에서 직접 확인해야 합니다.")
        }

        return lines.joined(separator: "\n")
    }

    private func summaryText(highCount: Int, mediumCount: Int, lowCount: Int) -> String {
        if highCount > 0 {
            return "높음 심각도 \(highCount)개, 중간 \(mediumCount)개, 낮음 \(lowCount)개의 이슈를 발견했습니다. 리뷰 승인 전에 높음 심각도 차이를 우선 수정하세요."
        }

        if mediumCount > 0 {
            return "중간 심각도 \(mediumCount)개와 낮음 \(lowCount)개의 이슈를 발견했습니다. 승인 전에 특정 영역의 visual cleanup이 필요합니다."
        }

        if lowCount > 0 {
            return "낮음 심각도 \(lowCount)개의 이슈를 발견했습니다. 화면은 전반적으로 가깝지만, 아래 항목은 빠르게 수동 확인하는 것이 좋습니다."
        }

        return "현재 threshold를 넘는 deterministic spacing 또는 color 차이는 감지되지 않았습니다."
    }

    private func findingLines(for findings: [VisualFinding], includeColors: Bool) -> [String] {
        findings.enumerated().flatMap { index, finding in
            var lines = [
                "\(index + 1). **\(finding.affectedArea)**",
                "   - **심각도:** \(koreanSeverity(finding.severity))",
                "   - **신뢰도:** \(koreanConfidence(finding.confidence))"
            ]

            if includeColors,
               let appColorHex = finding.appColorHex,
               let figmaColorHex = finding.figmaColorHex {
                lines.append("   - **샘플 색상:** 앱 \(appColorHex), Figma \(figmaColorHex)")
            }

            lines.append("   - **관찰:** \(finding.observedDifference)")
            lines.append("   - **확인할 부분:** \(finding.suggestedInvestigation)")
            return lines + [""]
        }
    }

    private func koreanSeverity(_ severity: FindingSeverity) -> String {
        switch severity {
        case .low:
            return "낮음"
        case .medium:
            return "중간"
        case .high:
            return "높음"
        }
    }

    private func koreanConfidence(_ confidence: FindingConfidence) -> String {
        switch confidence {
        case .low:
            return "낮음"
        case .medium:
            return "중간"
        case .high:
            return "높음"
        }
    }
}
