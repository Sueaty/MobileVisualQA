import SwiftUI

struct ScreenshotPreview: View {
    let screenshot: ScreenshotInput
    var findings: [VisualFinding] = []
    var selectedFindingIndex: Binding<Int?> = .constant(nil)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if findings.contains(where: { $0.location != nil }) {
                AnnotatedFigmaPreview(
                    screenshot: screenshot,
                    findings: findings,
                    selectedFindingIndex: selectedFindingIndex
                )
            } else {
                Image(nsImage: screenshot.image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: 320)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay {
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                    }
            }

            VStack(alignment: .leading, spacing: 6) {
                metadataRow("File", screenshot.filename)
                metadataRow("Dimensions", screenshot.dimensionsText)
                metadataRow("Aspect Ratio", screenshot.aspectRatioText)
            }
            .font(.callout)
        }
    }

    private func metadataRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(label)
                .foregroundStyle(.secondary)
                .frame(width: 92, alignment: .leading)

            Text(value)
                .lineLimit(1)
                .truncationMode(.middle)
                .textSelection(.enabled)
        }
    }
}
