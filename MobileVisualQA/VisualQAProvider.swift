import Foundation

enum VisualQAProviderKind: String, CaseIterable, Identifiable {
    case mock = "Mock"
    case openAI = "OpenAI"

    var id: String { rawValue }
}

struct VisualQAProviderInput {
    let appScreenshot: ScreenshotInput
    let figmaScreenshot: ScreenshotInput
    let colorFindings: [VisualFinding]
    let spacingFindings: [VisualFinding]
    let deterministicReportMarkdown: String
}

@MainActor
protocol VisualQAProvider {
    func generateReport(input: VisualQAProviderInput) async throws -> String
}

enum VisualQAProviderError: LocalizedError {
    case missingAPIKey
    case imageEncodingFailed
    case invalidResponse
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Add an OpenAI API key before running the OpenAI provider."
        case .imageEncodingFailed:
            return "One or both screenshots could not be encoded for the provider."
        case .invalidResponse:
            return "The provider returned a response the app could not read."
        case let .apiError(message):
            return message
        }
    }
}
