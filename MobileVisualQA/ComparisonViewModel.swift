import AppKit
import Combine
import Foundation

@MainActor
final class ComparisonViewModel: ObservableObject {
    @Published private(set) var appScreenshot: ScreenshotInput?
    @Published private(set) var figmaScreenshot: ScreenshotInput?
    @Published private(set) var reportMarkdown = ComparisonViewModel.emptyReportMarkdown
    @Published private(set) var lastErrorMessage: String?
    @Published private(set) var colorFindings: [VisualFinding] = []
    @Published private(set) var spacingFindings: [VisualFinding] = []
    @Published var selectedFindingIndex: Int?
    @Published var selectedProviderKind: VisualQAProviderKind = .mock
    @Published var selectedNormalizationMode: ImageNormalizationMode = .fitFigmaToApp
    @Published var openAIAPIKey = ""
    @Published private(set) var isComparing = false

    private let colorAnalyzer: ColorAnalyzer
    private let spacingAnalyzer: SpacingAnalyzer
    private let imageNormalizer: ImageNormalizer
    private let reportRenderer: MarkdownReportRenderer
    private let mockProvider: VisualQAProvider

    init(
        colorAnalyzer: ColorAnalyzer = ColorAnalyzer(),
        spacingAnalyzer: SpacingAnalyzer = SpacingAnalyzer(),
        imageNormalizer: ImageNormalizer = ImageNormalizer(),
        reportRenderer: MarkdownReportRenderer = MarkdownReportRenderer(),
        mockProvider: VisualQAProvider = MockVisualQAProvider()
    ) {
        self.colorAnalyzer = colorAnalyzer
        self.spacingAnalyzer = spacingAnalyzer
        self.imageNormalizer = imageNormalizer
        self.reportRenderer = reportRenderer
        self.mockProvider = mockProvider
    }

    var canCompare: Bool {
        appScreenshot != nil && figmaScreenshot != nil && !isComparing
    }

    var displayedFindings: [VisualFinding] {
        spacingFindings + colorFindings
    }

    var hasScaleMismatch: Bool {
        guard let appScreenshot, let figmaScreenshot else {
            return false
        }

        return appScreenshot.pixelSize != figmaScreenshot.pixelSize
    }

    func screenshot(for role: ScreenshotRole) -> ScreenshotInput? {
        switch role {
        case .app:
            appScreenshot
        case .figma:
            figmaScreenshot
        }
    }

    func loadImage(from url: URL, role: ScreenshotRole) {
        lastErrorMessage = nil

        guard isSupportedImage(url) else {
            lastErrorMessage = "Use a PNG or JPEG image."
            return
        }

        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        guard let image = NSImage(contentsOf: url),
              let pixelSize = Self.pixelSize(for: image)
        else {
            lastErrorMessage = "The selected image could not be loaded."
            return
        }

        let input = ScreenshotInput(
            role: role,
            sourceURL: url,
            filename: url.lastPathComponent,
            image: image,
            pixelSize: pixelSize
        )

        switch role {
        case .app:
            appScreenshot = input
        case .figma:
            figmaScreenshot = input
        }
        resetFindings()
    }

    func clear(_ role: ScreenshotRole) {
        switch role {
        case .app:
            appScreenshot = nil
        case .figma:
            figmaScreenshot = nil
        }
        reportMarkdown = Self.emptyReportMarkdown
        lastErrorMessage = nil
        resetFindings()
    }

    func clearAll() {
        appScreenshot = nil
        figmaScreenshot = nil
        reportMarkdown = Self.emptyReportMarkdown
        lastErrorMessage = nil
        resetFindings()
        isComparing = false
    }

    func clearError() {
        lastErrorMessage = nil
    }

    func compare() {
        Task {
            await runComparison()
        }
    }

    func runComparison() async {
        guard let appScreenshot, let figmaScreenshot else {
            return
        }

        isComparing = true
        lastErrorMessage = nil
        defer {
            isComparing = false
        }

        guard let normalizedPair = imageNormalizer.normalize(
            appScreenshot: appScreenshot,
            figmaScreenshot: figmaScreenshot,
            mode: selectedNormalizationMode
        ) else {
            lastErrorMessage = "이미지를 정규화할 수 없습니다."
            return
        }

        let normalizedAppScreenshot = normalizedScreenshot(
            from: appScreenshot,
            image: normalizedPair.appImage,
            pixelSize: normalizedPair.appPixelSize
        )
        let normalizedFigmaScreenshot = normalizedScreenshot(
            from: figmaScreenshot,
            image: normalizedPair.figmaImage,
            pixelSize: normalizedPair.figmaPixelSize
        )

        let colorFindings = colorAnalyzer.analyze(
            appImage: normalizedPair.appImage,
            figmaImage: normalizedPair.figmaImage
        )
        let spacingFindings = spacingAnalyzer.analyze(
            appImage: normalizedPair.appImage,
            figmaImage: normalizedPair.figmaImage
        )
        self.colorFindings = colorFindings
        self.spacingFindings = spacingFindings
        selectedFindingIndex = displayedFindings.isEmpty ? nil : 0

        let deterministicReport = reportRenderer.render(
            appScreenshot: appScreenshot,
            figmaScreenshot: figmaScreenshot,
            colorFindings: colorFindings,
            spacingFindings: spacingFindings,
            normalizationMode: selectedNormalizationMode
        )

        let providerInput = VisualQAProviderInput(
            appScreenshot: normalizedAppScreenshot,
            figmaScreenshot: normalizedFigmaScreenshot,
            colorFindings: colorFindings,
            spacingFindings: spacingFindings,
            deterministicReportMarkdown: deterministicReport
        )

        do {
            reportMarkdown = try await provider().generateReport(input: providerInput)
        } catch {
            reportMarkdown = deterministicReport
            lastErrorMessage = error.localizedDescription
        }
    }

    private func provider() -> VisualQAProvider {
        switch selectedProviderKind {
        case .mock:
            return mockProvider
        case .openAI:
            return OpenAIVisualQAProvider(apiKey: openAIAPIKey)
        }
    }

    private func resetFindings() {
        colorFindings = []
        spacingFindings = []
        selectedFindingIndex = nil
    }

    private func normalizedScreenshot(
        from screenshot: ScreenshotInput,
        image: NSImage,
        pixelSize: CGSize
    ) -> ScreenshotInput {
        ScreenshotInput(
            role: screenshot.role,
            sourceURL: screenshot.sourceURL,
            filename: screenshot.filename,
            image: image,
            pixelSize: pixelSize
        )
    }

    private func isSupportedImage(_ url: URL) -> Bool {
        let ext = url.pathExtension.lowercased()
        return ext == "png" || ext == "jpg" || ext == "jpeg"
    }

    private static func pixelSize(for image: NSImage) -> CGSize? {
        if let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            return CGSize(width: cgImage.width, height: cgImage.height)
        }

        guard let representation = image.representations.first else {
            return nil
        }

        return CGSize(width: representation.pixelsWide, height: representation.pixelsHigh)
    }

    private static let emptyReportMarkdown = """
    # Visual QA 리포트

    앱 스크린샷과 Figma 기준 이미지를 불러온 뒤 비교를 실행하면 QA 결과가 생성됩니다.
    """
}
