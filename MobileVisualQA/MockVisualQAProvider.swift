import Foundation

struct MockVisualQAProvider: VisualQAProvider {
    func generateReport(input: VisualQAProviderInput) async throws -> String {
        var lines: [String] = [
            input.deterministicReportMarkdown,
            "",
            "## Provider 메모",
            "Mock provider를 사용했습니다. 스크린샷이나 발견 항목은 네트워크로 전송되지 않았습니다.",
            "이 모드는 local demo와 deterministic validation에 사용하세요."
        ]

        if input.spacingFindings.isEmpty && input.colorFindings.isEmpty {
            lines.append("Mock provider는 추가 발견 항목을 만들지 않았습니다.")
        } else {
            lines.append("Mock provider는 AI rewriting 없이 deterministic finding을 그대로 유지했습니다.")
        }

        return lines.joined(separator: "\n")
    }
}
