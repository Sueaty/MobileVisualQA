import AppKit
import XCTest
@testable import MobileVisualQA

@MainActor
final class ComparisonViewModelTests: XCTestCase {
    func testCompareRequiresBothScreenshots() throws {
        let viewModel = ComparisonViewModel()

        XCTAssertFalse(viewModel.canCompare)

        viewModel.loadImage(from: try makePNG(width: 120, height: 240, name: "app"), role: .app)

        XCTAssertFalse(viewModel.canCompare)

        viewModel.loadImage(from: try makePNG(width: 120, height: 240, name: "figma"), role: .figma)

        XCTAssertTrue(viewModel.canCompare)
    }

    func testCompareCreatesColorReport() async throws {
        let viewModel = ComparisonViewModel()
        viewModel.loadImage(from: try makePNG(width: 120, height: 240, name: "app", color: .systemRed), role: .app)
        viewModel.loadImage(from: try makePNG(width: 120, height: 240, name: "figma", color: .systemBlue), role: .figma)

        await viewModel.runComparison()

        XCTAssertTrue(viewModel.reportMarkdown.contains("## 요약"))
        XCTAssertTrue(viewModel.reportMarkdown.contains("## 간격 발견 항목"))
        XCTAssertTrue(viewModel.reportMarkdown.contains("## 색상 발견 항목"))
        XCTAssertTrue(viewModel.reportMarkdown.contains("**샘플 색상:** 앱"))
        XCTAssertTrue(viewModel.reportMarkdown.contains("## 한계"))
        XCTAssertTrue(viewModel.reportMarkdown.contains("## Provider 메모"))
    }

    func testImageNormalizerFitsFigmaToAppSize() throws {
        let appURL = try makePNG(width: 120, height: 240, name: "app")
        let figmaURL = try makePNG(width: 60, height: 120, name: "figma")
        let appImage = try XCTUnwrap(NSImage(contentsOf: appURL))
        let figmaImage = try XCTUnwrap(NSImage(contentsOf: figmaURL))
        let appInput = ScreenshotInput(role: .app, sourceURL: appURL, filename: "app.png", image: appImage, pixelSize: CGSize(width: 120, height: 240))
        let figmaInput = ScreenshotInput(role: .figma, sourceURL: figmaURL, filename: "figma.png", image: figmaImage, pixelSize: CGSize(width: 60, height: 120))

        let normalized = try XCTUnwrap(ImageNormalizer().normalize(
            appScreenshot: appInput,
            figmaScreenshot: figmaInput,
            mode: .fitFigmaToApp
        ))
        let figmaBitmap = try XCTUnwrap(BitmapSampler(image: normalized.figmaImage))

        XCTAssertEqual(normalized.appPixelSize, CGSize(width: 120, height: 240))
        XCTAssertEqual(normalized.figmaPixelSize, CGSize(width: 120, height: 240))
        XCTAssertEqual(figmaBitmap.width, 120)
        XCTAssertEqual(figmaBitmap.height, 240)
        XCTAssertTrue(normalized.didScale)
    }

    func testComparisonReportIncludesSelectedNormalizationMode() async throws {
        let viewModel = ComparisonViewModel()
        viewModel.selectedNormalizationMode = .fitAppToFigma
        viewModel.loadImage(from: try makePNG(width: 60, height: 120, name: "app", color: .systemRed), role: .app)
        viewModel.loadImage(from: try makePNG(width: 120, height: 240, name: "figma", color: .systemBlue), role: .figma)

        await viewModel.runComparison()

        XCTAssertTrue(viewModel.hasScaleMismatch)
        XCTAssertTrue(viewModel.reportMarkdown.contains("앱 스크린샷을 Figma 기준 이미지 크기로 정규화했습니다"))
    }

    func testColorAnalyzerReportsAtLeastThreeFindingsForObviousDifferences() throws {
        let analyzer = ColorAnalyzer()
        let appImage = try XCTUnwrap(NSImage(contentsOf: try makePNG(width: 120, height: 240, name: "app", color: .systemRed)))
        let figmaImage = try XCTUnwrap(NSImage(contentsOf: try makePNG(width: 120, height: 240, name: "figma", color: .systemBlue)))

        let findings = analyzer.analyze(appImage: appImage, figmaImage: figmaImage)

        XCTAssertGreaterThanOrEqual(findings.count, 3)
        XCTAssertTrue(findings.allSatisfy { $0.category == .color })
        XCTAssertTrue(findings.allSatisfy { finding in
            guard let appColorHex = finding.appColorHex,
                  let figmaColorHex = finding.figmaColorHex
            else {
                return false
            }

            return appColorHex.hasPrefix("#") && figmaColorHex.hasPrefix("#")
        })
        XCTAssertTrue(findings.allSatisfy { $0.observedDifference.contains("샘플링") })
    }

    func testColorAnalyzerAddsFigmaMarkerLocations() throws {
        let analyzer = ColorAnalyzer()
        let appImage = try XCTUnwrap(NSImage(contentsOf: try makePNG(width: 120, height: 240, name: "app", color: .systemRed)))
        let figmaImage = try XCTUnwrap(NSImage(contentsOf: try makePNG(width: 120, height: 240, name: "figma", color: .systemBlue)))

        let findings = analyzer.analyze(appImage: appImage, figmaImage: figmaImage)

        XCTAssertFalse(findings.isEmpty)
        XCTAssertTrue(findings.allSatisfy { $0.location != nil })
        XCTAssertTrue(findings.allSatisfy { finding in
            guard let location = finding.location else {
                return false
            }

            return (0...1).contains(location.anchorPoint.x) && (0...1).contains(location.anchorPoint.y)
        })
    }

    func testColorAnalyzerIgnoresMinorDifferences() throws {
        let analyzer = ColorAnalyzer()
        let appImage = try XCTUnwrap(NSImage(contentsOf: try makePNG(width: 120, height: 240, name: "app", color: NSColor(calibratedRed: 0.50, green: 0.50, blue: 0.50, alpha: 1))))
        let figmaImage = try XCTUnwrap(NSImage(contentsOf: try makePNG(width: 120, height: 240, name: "figma", color: NSColor(calibratedRed: 0.51, green: 0.50, blue: 0.50, alpha: 1))))

        let findings = analyzer.analyze(appImage: appImage, figmaImage: figmaImage)

        XCTAssertTrue(findings.isEmpty)
    }

    func testSpacingAnalyzerReportsShiftedBounds() throws {
        let analyzer = SpacingAnalyzer()
        let appImage = try XCTUnwrap(NSImage(contentsOf: try makeLayoutPNG(name: "app", contentRect: CGRect(x: 30, y: 42, width: 60, height: 90))))
        let figmaImage = try XCTUnwrap(NSImage(contentsOf: try makeLayoutPNG(name: "figma", contentRect: CGRect(x: 18, y: 24, width: 60, height: 90))))

        let findings = analyzer.analyze(appImage: appImage, figmaImage: figmaImage)

        XCTAssertFalse(findings.isEmpty)
        XCTAssertTrue(findings.contains { $0.category == .spacing && $0.affectedArea == "top margin" })
        XCTAssertTrue(findings.contains { $0.observedDifference.contains("px") })
        XCTAssertTrue(findings.contains { $0.observedDifference.contains("Figma보다") })
    }

    func testSpacingAnalyzerAddsFigmaMarkerLocations() throws {
        let analyzer = SpacingAnalyzer()
        let appImage = try XCTUnwrap(NSImage(contentsOf: try makeLayoutPNG(name: "app", contentRect: CGRect(x: 30, y: 42, width: 60, height: 90))))
        let figmaImage = try XCTUnwrap(NSImage(contentsOf: try makeLayoutPNG(name: "figma", contentRect: CGRect(x: 18, y: 24, width: 60, height: 90))))

        let findings = analyzer.analyze(appImage: appImage, figmaImage: figmaImage)

        XCTAssertFalse(findings.isEmpty)
        XCTAssertTrue(findings.allSatisfy { $0.location != nil })
        XCTAssertTrue(findings.allSatisfy { finding in
            guard let location = finding.location else {
                return false
            }

            return (0...1).contains(location.anchorPoint.x) && (0...1).contains(location.anchorPoint.y)
        })
    }

    func testSpacingAnalyzerIgnoresTinyShifts() throws {
        let analyzer = SpacingAnalyzer()
        let appImage = try XCTUnwrap(NSImage(contentsOf: try makeLayoutPNG(name: "app", contentRect: CGRect(x: 20, y: 24, width: 60, height: 90))))
        let figmaImage = try XCTUnwrap(NSImage(contentsOf: try makeLayoutPNG(name: "figma", contentRect: CGRect(x: 18, y: 22, width: 60, height: 90))))

        let findings = analyzer.analyze(appImage: appImage, figmaImage: figmaImage)

        XCTAssertTrue(findings.isEmpty)
    }

    func testSpacingAnalyzerIgnoresLightDarkModeOnlyChanges() throws {
        let analyzer = SpacingAnalyzer()
        let appImage = try XCTUnwrap(NSImage(contentsOf: try makeThemedLayoutPNG(
            name: "app-dark",
            background: .black,
            surface: NSColor(calibratedWhite: 0.16, alpha: 1),
            content: .white
        )))
        let figmaImage = try XCTUnwrap(NSImage(contentsOf: try makeThemedLayoutPNG(
            name: "figma-light",
            background: .white,
            surface: NSColor(calibratedWhite: 0.92, alpha: 1),
            content: .black
        )))

        let findings = analyzer.analyze(appImage: appImage, figmaImage: figmaImage)

        XCTAssertTrue(findings.isEmpty)
    }

    func testMarkdownReportIncludesSummaryActionsAndLimitations() throws {
        let imageURL = try makePNG(width: 120, height: 240, name: "screen")
        let image = try XCTUnwrap(NSImage(contentsOf: imageURL))
        let appInput = ScreenshotInput(
            role: .app,
            sourceURL: imageURL,
            filename: "app.png",
            image: image,
            pixelSize: CGSize(width: 120, height: 240)
        )
        let figmaInput = ScreenshotInput(
            role: .figma,
            sourceURL: imageURL,
            filename: "figma.png",
            image: image,
            pixelSize: CGSize(width: 120, height: 240)
        )
        let report = MarkdownReportRenderer().render(
            appScreenshot: appInput,
            figmaScreenshot: figmaInput,
            colorFindings: [
                VisualFinding(
                    category: .color,
                    severity: .medium,
                    confidence: .high,
                    affectedArea: "primary content",
                    observedDifference: "Center sampled #FF0000 in the app image vs #0000FF in the Figma image.",
                    suggestedInvestigation: "Check the button token.",
                    appColorHex: "#FF0000",
                    figmaColorHex: "#0000FF"
                )
            ],
            spacingFindings: [
                VisualFinding(
                    category: .spacing,
                    severity: .low,
                    confidence: .low,
                    affectedArea: "top margin",
                    observedDifference: "App top margin is about 8 px larger than Figma.",
                    suggestedInvestigation: "Check safe-area handling.",
                    appColorHex: nil,
                    figmaColorHex: nil
                )
            ]
        )

        XCTAssertTrue(report.contains("중간 심각도 1개"))
        XCTAssertTrue(report.contains("## 다음 조치"))
        XCTAssertTrue(report.contains("## 한계"))
        XCTAssertTrue(report.contains("1개 항목은 신뢰도가 낮으므로"))
        XCTAssertTrue(report.contains("1. **top margin**"))
        XCTAssertTrue(report.contains("1. **primary content**"))
        XCTAssertTrue(report.contains("**심각도:**"))
        XCTAssertTrue(report.contains("**신뢰도:**"))
    }

    func testMockProviderKeepsAppOfflineAndAddsProviderNote() async throws {
        let imageURL = try makePNG(width: 120, height: 240, name: "screen")
        let image = try XCTUnwrap(NSImage(contentsOf: imageURL))
        let input = VisualQAProviderInput(
            appScreenshot: ScreenshotInput(role: .app, sourceURL: imageURL, filename: "app.png", image: image, pixelSize: CGSize(width: 120, height: 240)),
            figmaScreenshot: ScreenshotInput(role: .figma, sourceURL: imageURL, filename: "figma.png", image: image, pixelSize: CGSize(width: 120, height: 240)),
            colorFindings: [],
            spacingFindings: [],
            deterministicReportMarkdown: "# Visual QA 리포트"
        )

        let report = try await MockVisualQAProvider().generateReport(input: input)

        XCTAssertTrue(report.contains("# Visual QA 리포트"))
        XCTAssertTrue(report.contains("Mock provider를 사용했습니다"))
        XCTAssertTrue(report.contains("네트워크로 전송되지 않았습니다"))
    }

    func testOpenAIProviderPromptRequestsKoreanOutput() throws {
        let imageURL = try makePNG(width: 120, height: 240, name: "screen")
        let image = try XCTUnwrap(NSImage(contentsOf: imageURL))
        let input = VisualQAProviderInput(
            appScreenshot: ScreenshotInput(role: .app, sourceURL: imageURL, filename: "app.png", image: image, pixelSize: CGSize(width: 120, height: 240)),
            figmaScreenshot: ScreenshotInput(role: .figma, sourceURL: imageURL, filename: "figma.png", image: image, pixelSize: CGSize(width: 120, height: 240)),
            colorFindings: [],
            spacingFindings: [],
            deterministicReportMarkdown: "# Visual QA 리포트"
        )

        let prompt = OpenAIVisualQAProvider(apiKey: "test-key").prompt(input: input)

        XCTAssertTrue(prompt.contains("한국어 developer-facing Markdown"))
        XCTAssertTrue(prompt.contains("요약, 간격 발견 항목, 색상 발견 항목, 다음 조치, 한계"))
        XCTAssertTrue(prompt.contains("신뢰도가 낮은 항목"))
    }

    func testComparisonStoresFindingsForFigmaMarkersAndResetsOnClear() async throws {
        let viewModel = ComparisonViewModel()
        viewModel.loadImage(from: try makePNG(width: 120, height: 240, name: "app", color: .systemRed), role: .app)
        viewModel.loadImage(from: try makePNG(width: 120, height: 240, name: "figma", color: .systemBlue), role: .figma)

        await viewModel.runComparison()

        XCTAssertFalse(viewModel.displayedFindings.isEmpty)
        XCTAssertEqual(viewModel.selectedFindingIndex, 0)
        XCTAssertTrue(viewModel.displayedFindings.contains { $0.location != nil })

        viewModel.clear(.figma)

        XCTAssertTrue(viewModel.displayedFindings.isEmpty)
        XCTAssertNil(viewModel.selectedFindingIndex)
    }

    func testScreenshotMetadataFormatting() throws {
        let url = try makePNG(width: 390, height: 844, name: "screen")
        let image = try XCTUnwrap(NSImage(contentsOf: url))
        let input = ScreenshotInput(
            role: .app,
            sourceURL: url,
            filename: url.lastPathComponent,
            image: image,
            pixelSize: CGSize(width: 390, height: 844)
        )

        XCTAssertEqual(input.dimensionsText, "390 x 844 px")
        XCTAssertEqual(input.aspectRatioText, "0.462:1")
    }

    private func makePNG(width: Int, height: Int, name: String, color: NSColor = .systemBlue) throws -> URL {
        let image = NSImage(size: CGSize(width: width, height: height))
        image.lockFocus()
        color.setFill()
        NSRect(x: 0, y: 0, width: width, height: height).fill()
        image.unlockFocus()

        let tiffData = try XCTUnwrap(image.tiffRepresentation)
        let bitmap = try XCTUnwrap(NSBitmapImageRep(data: tiffData))
        let pngData = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(name)-\(UUID().uuidString).png")
        try pngData.write(to: url)
        return url
    }

    private func makeLayoutPNG(name: String, contentRect: CGRect) throws -> URL {
        let image = NSImage(size: CGSize(width: 120, height: 180))
        image.lockFocus()
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: 120, height: 180).fill()
        NSColor.black.setFill()
        NSRect(x: contentRect.minX, y: contentRect.minY, width: contentRect.width, height: contentRect.height).fill()
        image.unlockFocus()

        let tiffData = try XCTUnwrap(image.tiffRepresentation)
        let bitmap = try XCTUnwrap(NSBitmapImageRep(data: tiffData))
        let pngData = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(name)-layout-\(UUID().uuidString).png")
        try pngData.write(to: url)
        return url
    }

    private func makeThemedLayoutPNG(name: String, background: NSColor, surface: NSColor, content: NSColor) throws -> URL {
        let image = NSImage(size: CGSize(width: 120, height: 180))
        image.lockFocus()

        background.setFill()
        NSRect(x: 0, y: 0, width: 120, height: 180).fill()

        surface.setFill()
        NSRect(x: 18, y: 24, width: 84, height: 118).fill()

        content.setFill()
        NSRect(x: 30, y: 42, width: 60, height: 16).fill()
        NSRect(x: 30, y: 72, width: 48, height: 12).fill()
        NSRect(x: 30, y: 104, width: 60, height: 24).fill()

        image.unlockFocus()

        let tiffData = try XCTUnwrap(image.tiffRepresentation)
        let bitmap = try XCTUnwrap(NSBitmapImageRep(data: tiffData))
        let pngData = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(name)-theme-\(UUID().uuidString).png")
        try pngData.write(to: url)
        return url
    }
}
