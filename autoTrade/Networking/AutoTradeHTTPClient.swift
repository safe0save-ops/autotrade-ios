import Foundation

struct AutoTradeHTTPClient: Sendable {
    let baseURL: URL
    private static let defaultSession = URLSession(configuration: .ephemeral, delegate: NoRedirects(), delegateQueue: nil)

    let accessKey: String
    private let session: URLSession

    init(baseURL: URL, accessKey: String = "", session: URLSession? = nil) {
        self.baseURL = baseURL
        self.accessKey = accessKey
        self.session = session ?? Self.defaultSession
    }

    func get<Response: Decodable & Sendable>(
        _ path: String, query: [URLQueryItem] = []
    ) async throws -> Response {
        var parameters = query
        if !accessKey.isEmpty {
            parameters.append(.init(name: "key", value: accessKey))
        }

        let endpoint = baseURL.appending(path: path)
        guard var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false) else {
            throw AutoTradeAPIError.invalidURL
        }
        if !parameters.isEmpty {
            components.queryItems = parameters
            // Express читает + в строке запроса как пробел.
            components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        }
        guard let url = components.url else { throw AutoTradeAPIError.invalidURL }

        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.httpShouldHandleCookies = false
        // С ключом сервер перенаправляет запросы, которые принимают HTML.
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else { throw AutoTradeAPIError.invalidResponse }
        guard (200..<300).contains(response.statusCode) else {
            throw AutoTradeAPIError.httpStatus(response.statusCode)
        }
        return try JSONDecoder().decode(Response.self, from: data)
    }
}

// Останавливаем редиректы, чтобы ключ получил только выбранный сервер.
final class NoRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession, task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest
    ) async -> URLRequest? {
        nil
    }
}

enum AutoTradeAPIError: Error, Equatable {
    case invalidURL
    case invalidResponse
    case httpStatus(Int)
    case invalidPage

    var message: String {
        switch self {
        case .invalidURL: "Проверьте адрес сервера в настройках."
        case .invalidResponse, .invalidPage: "Сервер вернул неожиданные данные."
        case .httpStatus(401), .httpStatus(403): "Проверьте ключ доступа в настройках."
        case .httpStatus(let status): "Сервер вернул HTTP \(status)."
        }
    }

    static func message(for error: Error) -> String {
        if let error = error as? Self { return error.message }
        if error is DecodingError { return "Ответ сервера имеет неожиданный формат." }
        if let error = error as? URLError, error.code == .timedOut {
            return "Сервер не ответил вовремя. Попробуйте ещё раз."
        }
        return "Проверьте подключение и доступность сервера."
    }
}
