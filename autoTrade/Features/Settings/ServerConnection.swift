import Foundation

struct ServerConnection: Equatable {
    let url: URL
    let accessKey: String

    init?(address: String, accessKey: String) {
        let address = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let components = URLComponents(string: address),
              ["http", "https"].contains(components.scheme?.lowercased() ?? ""),
              let host = components.host, !host.isEmpty,
              components.user == nil, components.password == nil,
              components.query == nil, components.fragment == nil,
              let url = components.url else { return nil }

        self.url = url
        self.accessKey = accessKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
