import AppKit
import Foundation

struct OpenAIVisualQAProvider: VisualQAProvider {
    let apiKey: String
    let model: String
    let session: URLSession

    init(apiKey: String, model: String = "gpt-5.5", session: URLSession = .shared) {
        self.apiKey = apiKey
        self.model = model
        self.session = session
    }

    func generateReport(input: VisualQAProviderInput) async throws -> String {
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw VisualQAProviderError.missingAPIKey
        }

        guard let appImageURL = dataURL(for: input.appScreenshot),
              let figmaImageURL = dataURL(for: input.figmaScreenshot)
        else {
            throw VisualQAProviderError.imageEncodingFailed
        }

        var request = URLRequest(url: URL(string: "https://api.openai.com/v1/responses")!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody(
            input: input,
            appImageURL: appImageURL,
            figmaImageURL: figmaImageURL
        ))

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw VisualQAProviderError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            throw VisualQAProviderError.apiError(apiErrorMessage(from: data) ?? "OpenAI request failed with status \(httpResponse.statusCode).")
        }

        guard let outputText = outputText(from: data), !outputText.isEmpty else {
            throw VisualQAProviderError.invalidResponse
        }

        return outputText
    }

    private func requestBody(input: VisualQAProviderInput, appImageURL: String, figmaImageURL: String) -> [String: Any] {
        [
            "model": model,
            "input": [
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "input_text",
                            "text": prompt(input: input)
                        ],
                        [
                            "type": "input_image",
                            "image_url": appImageURL,
                            "detail": "high"
                        ],
                        [
                            "type": "input_image",
                            "image_url": figmaImageURL,
                            "detail": "high"
                        ]
                    ]
                ]
            ]
        ]
    }

    func prompt(input: VisualQAProviderInput) -> String {
        """
        당신은 모바일 앱 스크린샷을 Figma 기준 이미지와 비교해 리뷰하는 Visual QA assistant입니다.

        첫 번째 이미지는 구현된 앱 스크린샷입니다. 두 번째 이미지는 Figma 기준 이미지입니다.

        아래 deterministic Visual QA 리포트를 한국어 developer-facing Markdown으로 다시 작성하세요.
        반드시 같은 섹션 구조를 유지하세요: 요약, 간격 발견 항목, 색상 발견 항목, 다음 조치, 한계.
        deterministic report 또는 visible screenshots로 뒷받침되지 않는 finding을 만들지 마세요.
        신뢰도가 낮은 항목은 한국어로 명확히 낮은 신뢰도라고 표시하세요.
        hex color, padding, margin, Figma, PR 같은 기술 용어는 필요하면 영어 그대로 유지해도 됩니다.

        Deterministic report:
        \(input.deterministicReportMarkdown)
        """
    }

    private func dataURL(for screenshot: ScreenshotInput) -> String? {
        guard let data = pngData(from: screenshot.image) else {
            return nil
        }

        return "data:image/png;base64,\(data.base64EncodedString())"
    }

    private func pngData(from image: NSImage) -> Data? {
        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData)
        else {
            return nil
        }

        return bitmap.representation(using: .png, properties: [:])
    }

    private func outputText(from data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        if let outputText = object["output_text"] as? String {
            return outputText
        }

        guard let output = object["output"] as? [[String: Any]] else {
            return nil
        }

        return output.compactMap { item in
            guard let content = item["content"] as? [[String: Any]] else {
                return nil
            }

            return content.compactMap { contentItem in
                contentItem["text"] as? String
            }.joined(separator: "\n")
        }
        .filter { !$0.isEmpty }
        .joined(separator: "\n")
    }

    private func apiErrorMessage(from data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let error = object["error"] as? [String: Any],
              let message = error["message"] as? String
        else {
            return nil
        }

        return message
    }
}
