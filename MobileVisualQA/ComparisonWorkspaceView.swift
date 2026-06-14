import SwiftUI

struct ComparisonWorkspaceView: View {
    @StateObject private var viewModel = ComparisonViewModel()

    var body: some View {
        VStack(spacing: 0) {
            header

            Divider()

            HSplitView {
                inputWorkspace
                    .frame(minWidth: 600)

                FindingsReportView(
                    markdown: viewModel.reportMarkdown,
                    findings: viewModel.displayedFindings,
                    selectedFindingIndex: $viewModel.selectedFindingIndex
                )
                    .frame(minWidth: 320)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .alert("Image could not be loaded", isPresented: errorBinding) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.lastErrorMessage ?? "Try a PNG or JPEG image.")
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Mobile Visual QA")
                    .font(.title2.weight(.semibold))
                Text("앱 스크린샷과 Figma export를 비교합니다.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            providerControls

            Button("Clear") {
                viewModel.clearAll()
            }
            .keyboardShortcut(.delete, modifiers: [.command])

            Button(viewModel.isComparing ? "분석 중..." : "비교") {
                viewModel.compare()
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.return, modifiers: [.command])
            .disabled(!viewModel.canCompare)
        }
        .padding(20)
    }

    private var providerControls: some View {
        HStack(spacing: 8) {
            Picker("Provider", selection: $viewModel.selectedProviderKind) {
                ForEach(VisualQAProviderKind.allCases) { providerKind in
                    Text(providerKind.rawValue).tag(providerKind)
                }
            }
            .labelsHidden()
            .frame(width: 112)

            if viewModel.selectedProviderKind == .openAI {
                SecureField("OpenAI API key", text: $viewModel.openAIAPIKey)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 210)
            }
        }
    }

    private var inputWorkspace: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(ScreenshotRole.allCases) { role in
                        ImageDropZone(
                            role: role,
                            screenshot: viewModel.screenshot(for: role),
                            findings: role == .figma ? viewModel.displayedFindings : [],
                            selectedFindingIndex: $viewModel.selectedFindingIndex,
                            onLoad: { url in viewModel.loadImage(from: url, role: role) },
                            onClear: { viewModel.clear(role) }
                        )
                    }
                }

                if let mismatchText {
                    Label(mismatchText, systemImage: "exclamationmark.triangle")
                        .font(.callout)
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 2)
                }

                NormalizationControl(
                    mode: $viewModel.selectedNormalizationMode,
                    hasScaleMismatch: viewModel.hasScaleMismatch
                )

                annotatedResultSection
            }
            .padding(20)
        }
    }

    @ViewBuilder
    private var annotatedResultSection: some View {
        if let figma = viewModel.figmaScreenshot,
           viewModel.displayedFindings.contains(where: { $0.location != nil }) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text("수정 위치 크게 보기")
                        .font(.headline)

                    Spacer()

                    Text("\(viewModel.displayedFindings.count)개 표시")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                AnnotatedFigmaPreview(
                    screenshot: figma,
                    findings: viewModel.displayedFindings,
                    height: 620,
                    selectedFindingIndex: $viewModel.selectedFindingIndex
                )
            }
        }
    }

    private var mismatchText: String? {
        guard let app = viewModel.appScreenshot,
              let figma = viewModel.figmaScreenshot,
              app.pixelSize != figma.pixelSize
        else {
            return nil
        }

        return "이미지 크기가 다릅니다. 선택한 정규화 모드로 맞춘 뒤 분석됩니다."
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.lastErrorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    viewModel.clearError()
                }
            }
        )
    }
}
