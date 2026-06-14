import SwiftUI
import UniformTypeIdentifiers

struct ImageDropZone: View {
    let role: ScreenshotRole
    let screenshot: ScreenshotInput?
    let findings: [VisualFinding]
    @Binding var selectedFindingIndex: Int?
    let onLoad: (URL) -> Void
    let onClear: () -> Void

    @State private var isImporterPresented = false
    @State private var isDropTargeted = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(role.title)
                    .font(.headline)

                Spacer()

                Button("Choose") {
                    isImporterPresented = true
                }

                if screenshot != nil {
                    Button("Clear", role: .destructive) {
                        onClear()
                    }
                }
            }

            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(backgroundColor)
                    .strokeBorder(borderColor, style: StrokeStyle(lineWidth: 1.5, dash: screenshot == nil ? [8, 6] : []))

                if let screenshot {
                    loadedPreview(for: screenshot)
                        .padding(12)
                } else {
                    emptyState
                        .padding(24)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 420)
            .dropDestination(for: URL.self) { urls, _ in
                guard let imageURL = urls.first else {
                    return false
                }
                onLoad(imageURL)
                return true
            } isTargeted: { isTargeted in
                isDropTargeted = isTargeted
            }
            .fileImporter(
                isPresented: $isImporterPresented,
                allowedContentTypes: [.png, .jpeg],
                allowsMultipleSelection: false
            ) { result in
                guard case let .success(urls) = result,
                      let url = urls.first
                else {
                    return
                }
                onLoad(url)
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func loadedPreview(for screenshot: ScreenshotInput) -> some View {
        if role == .figma {
            ScreenshotPreview(
                screenshot: screenshot,
                findings: findings,
                selectedFindingIndex: $selectedFindingIndex
            )
        } else {
            ScreenshotPreview(screenshot: screenshot)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "photo")
                .font(.system(size: 40, weight: .regular))
                .foregroundStyle(.secondary)

            Text(role.placeholder)
                .font(.body.weight(.medium))

            Text("PNG or JPEG")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
    }

    private var backgroundColor: Color {
        if isDropTargeted {
            return Color.accentColor.opacity(0.12)
        }
        return Color(nsColor: .controlBackgroundColor)
    }

    private var borderColor: Color {
        isDropTargeted ? Color.accentColor : Color(nsColor: .separatorColor)
    }
}
