import AppKit
import SwiftUI

struct FindingsReportView: View {
    let markdown: String
    let findings: [VisualFinding]
    @Binding var selectedFindingIndex: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("QA 리포트")
                    .font(.headline)

                Spacer()

                Button("복사") {
                    copyMarkdown()
                }
            }

            if !findings.isEmpty {
                findingIndex
            }

            ScrollView {
                Text(markdown)
                    .font(.system(.body, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
                    .padding(14)
            }
            .background(Color(nsColor: .textBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
            }
        }
        .padding(20)
        .background(Color(nsColor: .underPageBackgroundColor))
    }

    private var findingIndex: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Figma 표시")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(findings.enumerated()), id: \.offset) { index, finding in
                        Button {
                            selectedFindingIndex = index
                        } label: {
                            HStack(spacing: 6) {
                                Text("\(index + 1)")
                                    .font(.caption.weight(.bold))
                                    .frame(width: 22, height: 22)
                                    .foregroundStyle(.white)
                                    .background(markerColor(for: finding), in: Circle())

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(finding.affectedArea)
                                        .font(.caption.weight(.semibold))
                                        .lineLimit(1)
                                    Text("\(finding.category.rawValue) · \(finding.severity.rawValue)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(selectedFindingIndex == index ? Color.accentColor.opacity(0.14) : Color(nsColor: .controlBackgroundColor))
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(selectedFindingIndex == index ? Color.accentColor : Color(nsColor: .separatorColor), lineWidth: 1)
                            }
                        }
                        .buttonStyle(.plain)
                        .help(finding.observedDifference)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func copyMarkdown() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(markdown, forType: .string)
    }

    private func markerColor(for finding: VisualFinding) -> Color {
        switch finding.category {
        case .color:
            return .purple
        case .spacing:
            return .orange
        }
    }
}
