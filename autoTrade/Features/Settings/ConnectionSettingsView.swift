import SwiftUI

struct ConnectionSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var address: String
    @State private var key: String
    @State private var serverMode: Bool
    let onApply: (ServerConnection?) -> Void

    init(connection: ServerConnection?, onApply: @escaping (ServerConnection?) -> Void) {
        _address = State(initialValue: connection?.url.absoluteString ?? "http://127.0.0.1:3099")
        _key = State(initialValue: connection?.accessKey ?? "")
        _serverMode = State(initialValue: connection != nil)
        self.onApply = onApply
    }

    private var connection: ServerConnection? {
        ServerConnection(address: address, accessKey: key)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Источник данных", selection: $serverMode) {
                        Text("Демо").tag(false)
                        Text("Сервер").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("connection.source")
                }

                if serverMode {
                    Section {
                        TextField("Адрес сервера", text: $address)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .accessibilityIdentifier("connection.address")
                        SecureField("Ключ доступа", text: $key)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } footer: {
                        Text("На iPhone укажите адрес Mac в локальной сети. Ключ можно оставить пустым, если сервер его не требует.")
                    }

                    if connection == nil && !address.isEmpty {
                        Text("Введите адрес с http:// или https://.")
                            .foregroundStyle(.orange)
                    }
                }
            }
            .navigationTitle("Подключение")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Применить") {
                        dismiss()
                        onApply(serverMode ? connection : nil)
                    }
                    .disabled(serverMode && connection == nil)
                    .accessibilityIdentifier("connection.apply")
                }
            }
        }
    }
}
