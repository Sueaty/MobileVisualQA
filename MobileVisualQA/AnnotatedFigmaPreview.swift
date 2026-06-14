import SwiftUI

struct AnnotatedFigmaPreview: View {
    let screenshot: ScreenshotInput
    let findings: [VisualFinding]
    var height: CGFloat = 320
    @Binding var selectedFindingIndex: Int?

    var body: some View {
        GeometryReader { geometry in
            let imageRect = fittedImageRect(in: geometry.size)

            ZStack(alignment: .topLeading) {
                Image(nsImage: screenshot.image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipShape(RoundedRectangle(cornerRadius: 6))

                ForEach(Array(findings.enumerated()), id: \.offset) { index, finding in
                    if let location = finding.location {
                        FindingMarkerOverlay(
                            number: index + 1,
                            finding: finding,
                            isSelected: selectedFindingIndex == index
                        ) {
                            selectedFindingIndex = index
                        } onDismiss: {
                            selectedFindingIndex = nil
                        }
                        .position(markerPoint(for: location, in: imageRect))
                    }
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
    }

    private func markerPoint(for location: VisualFindingLocation, in imageRect: CGRect) -> CGPoint {
        CGPoint(
            x: imageRect.minX + (location.anchorPoint.x * imageRect.width),
            y: imageRect.minY + (location.anchorPoint.y * imageRect.height)
        )
    }

    private func fittedImageRect(in containerSize: CGSize) -> CGRect {
        guard screenshot.pixelSize.width > 0,
              screenshot.pixelSize.height > 0,
              containerSize.width > 0,
              containerSize.height > 0
        else {
            return CGRect(origin: .zero, size: containerSize)
        }

        let imageAspect = screenshot.pixelSize.width / screenshot.pixelSize.height
        let containerAspect = containerSize.width / containerSize.height

        if containerAspect > imageAspect {
            let height = containerSize.height
            let width = height * imageAspect
            return CGRect(
                x: (containerSize.width - width) / 2,
                y: 0,
                width: width,
                height: height
            )
        }

        let width = containerSize.width
        let height = width / imageAspect
        return CGRect(
            x: 0,
            y: (containerSize.height - height) / 2,
            width: width,
            height: height
        )
    }
}
