import SwiftUI

struct FindingMarkerOverlay: View {
    let number: Int
    let finding: VisualFinding
    let isSelected: Bool
    let onSelect: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        Button(action: onSelect) {
            ZStack {
                Circle()
                    .fill(markerColor)
                    .frame(width: isSelected ? 34 : 28, height: isSelected ? 34 : 28)
                    .shadow(color: .black.opacity(0.24), radius: 4, y: 2)

                Circle()
                    .stroke(Color.white, lineWidth: 2)
                    .frame(width: isSelected ? 34 : 28, height: isSelected ? 34 : 28)

                Text("\(number)")
                    .font(.system(size: isSelected ? 14 : 12, weight: .bold))
                    .foregroundStyle(.white)
                    .monospacedDigit()
            }
        }
        .buttonStyle(.plain)
        .help(tooltipText)
        .popover(isPresented: popoverBinding) {
            VStack(alignment: .leading, spacing: 8) {
                Text(koreanTitle)
                    .font(.headline)

                Text(finding.observedDifference)
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)

                HStack {
                    Label(koreanSeverity, systemImage: "exclamationmark.circle")
                    Label(koreanConfidence, systemImage: "scope")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .frame(width: 280, alignment: .leading)
            .padding(14)
        }
        .accessibilityLabel("Finding \(number), \(koreanTitle)")
    }

    private var popoverBinding: Binding<Bool> {
        Binding(
            get: { isSelected },
            set: { isPresented in
                if !isPresented {
                    onDismiss()
                }
            }
        )
    }

    private var markerColor: Color {
        switch finding.category {
        case .color:
            return .purple
        case .spacing:
            return .orange
        }
    }

    private var koreanTitle: String {
        switch finding.category {
        case .color:
            return "색상 수정 위치: \(finding.affectedArea)"
        case .spacing:
            return "간격 수정 위치: \(finding.affectedArea)"
        }
    }

    private var koreanSeverity: String {
        switch finding.severity {
        case .low:
            return "심각도 낮음"
        case .medium:
            return "심각도 중간"
        case .high:
            return "심각도 높음"
        }
    }

    private var koreanConfidence: String {
        switch finding.confidence {
        case .low:
            return "신뢰도 낮음"
        case .medium:
            return "신뢰도 중간"
        case .high:
            return "신뢰도 높음"
        }
    }

    private var tooltipText: String {
        "\(koreanTitle)\n\(koreanSeverity), \(koreanConfidence)"
    }
}
