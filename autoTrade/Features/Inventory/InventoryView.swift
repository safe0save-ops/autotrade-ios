import SwiftUI

struct InventoryView: View {
    // При вводе текста и смене ранга используем ту же модель.
    @State private var model: InventoryModel
    @State private var search = ""
    @State private var rank: String?

    init(api: any InventoryServing) {
        _model = State(initialValue: InventoryModel(api: api))
    }

    private var query: InventoryQuery {
        InventoryQuery(search: search, rank: rank)
    }

    var body: some View {
        List {
            if model.query != query || (model.cards.isEmpty && model.isReloading) {
                ProgressView("Загрузка инвентаря")
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            } else if model.cards.isEmpty, let error = model.reloadError {
                LoadErrorView(title: "Инвентарь недоступен", message: error, retry: refresh)
                    .listRowBackground(Color.clear)
            } else if model.cards.isEmpty {
                ContentUnavailableView(
                    query.hasFilters ? "Карты не найдены" : "Инвентарь пуст",
                    systemImage: query.hasFilters ? "magnifyingglass" : "rectangle.stack",
                    description: Text(query.hasFilters ? "Измените запрос или ранг." : "Здесь появятся карты из коллекции.")
                )
                .listRowBackground(Color.clear)
            } else {
                if let error = model.reloadError {
                    LoadErrorView(title: "Обновление не удалось", message: error, retry: refresh)
                }

                Section {
                    ForEach(model.cards) { card in
                        NavigationLink {
                            InventoryDetail(card: card)
                        } label: {
                            InventoryRow(card: card)
                        }
                    }
                } header: {
                    if let total = model.total {
                        Text("Видов карт: \(total.formatted())")
                    }
                }

                if model.hasMore {
                    Section {
                        if model.isLoadingMore {
                            ProgressView("Загрузка страницы")
                        } else {
                            if let error = model.paginationError {
                                Text(error).font(.footnote).foregroundStyle(.secondary)
                            }
                            Button(model.paginationError == nil ? "Загрузить ещё" : "Повторить загрузку страницы") {
                                Task { await model.loadMore() }
                            }
                            .disabled(model.isReloading)
                            .accessibilityIdentifier("inventory.more")
                        }
                    }
                }
            }
        }
        .navigationTitle("Инвентарь")
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Название или серия")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                RankPicker(rank: $rank)
            }
        }
        // SwiftUI отменяет старую задачу при смене поиска или ранга.
        .task(id: query) { [query] in
            let filterChanged = model.query != nil && query.search != model.query?.search
            if model.query != query || model.total == nil {
                await model.reload(query, debounce: filterChanged)
            }
        }
        .refreshable { await refresh() }
    }

    private func refresh() async {
        await model.reload(query)
    }
}

#Preview("Данные") {
    NavigationStack { InventoryView(api: DemoAPI()) }
}

#Preview("Пустой список") {
    NavigationStack { InventoryView(api: InventoryPreviewAPI(fails: false)) }
}

#Preview("Ошибка") {
    NavigationStack { InventoryView(api: InventoryPreviewAPI(fails: true)) }
}

private struct InventoryPreviewAPI: InventoryServing {
    let fails: Bool

    func page(for query: InventoryQuery, offset: Int) async throws -> InventoryPage {
        if fails { throw AutoTradeAPIError.httpStatus(503) }
        return InventoryPage(total: 0, offset: offset, items: [])
    }
}
