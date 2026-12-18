import SwiftUI

struct LoadErrorView: View {
    let title: String
    let message: String
    let retry: @MainActor () async -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: "exclamationmark.triangle")
                .font(.headline)
            Text(message).font(.subheadline).foregroundStyle(.secondary)
            Button("Повторить") {
                Task { await retry() }
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 6)
    }
}
