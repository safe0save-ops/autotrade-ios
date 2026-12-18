import SwiftUI

struct InventoryRow: View {
    let card: InventoryCard

    var body: some View {
        HStack(spacing: 12) {
            RankBadge(rank: card.rank)
            VStack(alignment: .leading, spacing: 4) {
                Text(card.name)
                    .font(.headline)
                if let manga = card.manga, !manga.isEmpty {
                    Text(manga).font(.subheadline).foregroundStyle(.secondary)
                }
                Text("Копий: \(card.copies.formatted())")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            if card.isRestricted {
                Image(systemName: "lock.shield")
                    .foregroundStyle(.orange)
                    .accessibilityLabel("С ограничениями")
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

struct RankBadge: View {
    let rank: String

    var body: some View {
        Text(rank)
            .font(.subheadline.weight(.bold).monospaced())
            .foregroundStyle(.mint)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(.mint.opacity(0.13), in: RoundedRectangle(cornerRadius: 9))
            .accessibilityLabel(rank == "—" ? "Ранг не указан" : "Ранг \(rank)")
    }
}
