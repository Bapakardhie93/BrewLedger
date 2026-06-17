import Foundation

enum APIError: Error {
    case invalidURL
    case noData
    case decodingError(String)
    case serverError(statusCode: Int, message: String?)
    case transportError(String)
    case unauthorized
}

extension APIError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Alamat server tidak valid."
        case .noData:
            return "Server tidak mengirim data."
        case .decodingError(let detail):
            return "Format respons API tidak sesuai. \(detail)"
        case .serverError(let statusCode, let message):
            if let message, !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return message
            }
            switch statusCode {
            case 400:
                return "Permintaan tidak valid. Periksa kembali data yang diisi."
            case 401:
                return "Username atau password salah."
            case 403:
                return "Anda tidak memiliki izin untuk melakukan aksi ini."
            case 409:
                return "Aksi belum bisa diproses karena data terbaru sudah berubah. Silakan refresh lalu coba lagi."
            case 404:
                return "Data atau endpoint yang diminta tidak ditemukan."
            case 422:
                return "Data tidak dapat diproses oleh server."
            case 500...599:
                return "Terjadi kesalahan pada server (status \(statusCode))."
            default:
                return "Server mengembalikan status \(statusCode)."
            }
        case .transportError(let message):
            return "Tidak dapat terhubung ke server. \(message)"
        case .unauthorized:
            return "Sesi berakhir atau Anda tidak memiliki akses."
        }
    }
}

private struct APIErrorResponse: Decodable {
    let message: String?
    let error: String?
    let errors: [String: [String]]?

    enum CodingKeys: String, CodingKey {
        case message, error, errors
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        message = try? container.decode(String.self, forKey: .message)
        error = try? container.decode(String.self, forKey: .error)

        if let values = try? container.decode([String: [String]].self, forKey: .errors) {
            errors = values
        } else if let values = try? container.decode([String: String].self, forKey: .errors) {
            errors = values.mapValues { [$0] }
        } else {
            errors = nil
        }
    }

    var displayMessage: String? {
        if let message, !message.isEmpty {
            return message
        }
        if let error, !error.isEmpty {
            return error
        }
        return errors?
            .sorted { $0.key < $1.key }
            .flatMap { field, messages in
                messages.map { "\(field): \($0)" }
            }
            .joined(separator: "\n")
    }
}

final class NetworkClient {
    static let shared = NetworkClient()

    private let session: URLSession
    private let tokenStore: TokenStoring

    init(
        session: URLSession = .shared,
        tokenStore: TokenStoring = TokenManager.shared
    ) {
        self.session = session
        self.tokenStore = tokenStore
    }

    func request<T: Decodable>(
        endpoint: String,
        method: String = "GET",
        body: Data? = nil,
        requiresAuth: Bool = true,
        headers: [String: String] = [:]
    ) async throws -> T {
        let request = try makeRequest(
            endpoint: endpoint,
            method: method,
            body: body,
            requiresAuth: requiresAuth,
            headers: headers
        )
        let data = try await perform(request, notifiesUnauthorized: requiresAuth)

        guard !data.isEmpty else {
            throw APIError.noData
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error.localizedDescription)
        }
    }

    func requestOptional<T: Decodable>(
        endpoint: String,
        method: String = "GET",
        body: Data? = nil,
        requiresAuth: Bool = true,
        headers: [String: String] = [:]
    ) async throws -> T? {
        let request = try makeRequest(
            endpoint: endpoint,
            method: method,
            body: body,
            requiresAuth: requiresAuth,
            headers: headers
        )
        let data = try await perform(request, notifiesUnauthorized: requiresAuth)

        guard !data.isEmpty else {
            return nil
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error.localizedDescription)
        }
    }

    func requestVoid(
        endpoint: String,
        method: String = "GET",
        body: Data? = nil,
        requiresAuth: Bool = true,
        headers: [String: String] = [:]
    ) async throws {
        let request = try makeRequest(
            endpoint: endpoint,
            method: method,
            body: body,
            requiresAuth: requiresAuth,
            headers: headers
        )
        _ = try await perform(request, notifiesUnauthorized: requiresAuth)
    }

    func requestText(
        endpoint: String,
        requiresAuth: Bool = true,
        headers: [String: String] = [:]
    ) async throws -> String {
        let request = try makeRequest(
            endpoint: endpoint,
            method: "GET",
            body: nil,
            requiresAuth: requiresAuth,
            headers: headers
        )
        let data = try await perform(request, notifiesUnauthorized: requiresAuth)

        guard let text = String(data: data, encoding: .utf8) else {
            throw APIError.noData
        }
        return text
    }

    private func makeRequest(
        endpoint: String,
        method: String,
        body: Data?,
        requiresAuth: Bool,
        headers: [String: String]
    ) throws -> URLRequest {
        guard let baseURL = URL(string: Constants.baseURL),
              let url = URL(string: endpoint, relativeTo: baseURL)?.absoluteURL else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.httpBody = body
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if body != nil {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        if requiresAuth {
            guard let token = tokenStore.getToken(), !token.isEmpty else {
                notifySessionExpired()
                throw APIError.unauthorized
            }
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        headers.forEach { key, value in
            request.setValue(value, forHTTPHeaderField: key)
        }

        return request
    }

    private func perform(_ request: URLRequest, notifiesUnauthorized: Bool) async throws -> Data {
        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError {
            throw APIError.transportError(error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.serverError(statusCode: 0, message: nil)
        }

        if httpResponse.statusCode == 401 {
            let message = try? JSONDecoder()
                .decode(APIErrorResponse.self, from: data)
                .displayMessage

            if notifiesUnauthorized {
                notifySessionExpired()
                throw APIError.unauthorized
            }

            throw APIError.serverError(statusCode: httpResponse.statusCode, message: message)
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            let message = try? JSONDecoder()
                .decode(APIErrorResponse.self, from: data)
                .displayMessage
            throw APIError.serverError(
                statusCode: httpResponse.statusCode,
                message: message
            )
        }

        return data
    }

    private func notifySessionExpired() {
        NotificationCenter.default.post(name: .sessionExpired, object: nil)
    }
}
