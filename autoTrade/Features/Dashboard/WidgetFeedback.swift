import SwiftUI

@MainActor
@ViewBuilder
func widgetFeedback(
    _ widgets: Loadable<Widgets>, serviceError: String?, retry: @escaping @MainActor () async -> Void
) -> some View {
    if let error = widgets.error {
        LoadErrorView(title: "Сводка не обновилась", message: error, retry: retry)
    } else if serviceError != nil {
        LoadErrorView(title: "Сводка недоступна", message: "Сервер не смог загрузить данные раздела.", retry: retry)
    } else if widgets.value == nil {
        ProgressView("Загрузка сводки")
    }
}
