import SwiftUI

struct NormalizationControl: View {
    @Binding var mode: ImageNormalizationMode
    let hasScaleMismatch: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("정규화")
                    .font(.headline)

                Spacer()

                Text(hasScaleMismatch ? "크기 불일치" : "동일 크기")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(hasScaleMismatch ? .orange : .secondary)
            }

            Picker("정규화 모드", selection: $mode) {
                ForEach(ImageNormalizationMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .disabled(!hasScaleMismatch)

            Text(mode.reportDescription)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}
