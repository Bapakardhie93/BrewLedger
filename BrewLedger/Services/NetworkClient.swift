import Foundation

enum APIError: Error {
    case invalidURL
    case noData
    case decodingError(String)
    case serverError(statusCode: Int, message: String?)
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
            return message ?? "Server mengembalikan status \(statusCode)."
        case .unauthorized:
            return "Sesi berakhir atau Anda tidak memiliki akses."
        }
    }
}

private struct APIErrorResponse: Decodable {
    let message: String?
}

class NetworkClient {
    static let shared = NetworkClient()
    
    // We'll manage token using AppStorage or pass it explicitly.
    // For simplicity, we can fetch it directly from UserDefaults since AppStorage uses UserDefaults under the hood.
    var token: String? {
        UserDefaults.standard.string(forKey: "jwt_token")
    }
    
    func request<T: Codable>(endpoint: String, method: String = "GET", body: Data? = nil, requiresAuth: Bool = true) async throws -> T {
        guard let url = URL(string: Constants.baseURL + endpoint) else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        if requiresAuth {
            guard let token = token else {
                throw APIError.unauthorized
            }
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        request.httpBody = body
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.serverError(statusCode: 0, message: nil)
        }
        
        if httpResponse.statusCode == 401 {
            throw APIError.unauthorized
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            let message = try? JSONDecoder().decode(APIErrorResponse.self, from: data).message
            throw APIError.serverError(
                statusCode: httpResponse.statusCode,
                message: message
            )
        }
        
        do {
            let decoder = JSONDecoder()
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error.localizedDescription)
        }
    }
    
    func requestVoid(endpoint: String, method: String = "GET", body: Data? = nil, requiresAuth: Bool = true) async throws {
        guard let url = URL(string: Constants.baseURL + endpoint) else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        if requiresAuth {
            guard let token = token else {
                throw APIError.unauthorized
            }
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        request.httpBody = body
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.serverError(statusCode: 0, message: nil)
        }
        
        if httpResponse.statusCode == 401 {
            throw APIError.unauthorized
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            let message = try? JSONDecoder().decode(APIErrorResponse.self, from: data).message
            throw APIError.serverError(
                statusCode: httpResponse.statusCode,
                message: message
            )
        }
    }

    func requestText(endpoint: String, requiresAuth: Bool = true) async throws -> String {
        guard let url = URL(string: Constants.baseURL + endpoint) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        if requiresAuth {
            guard let token else {
                throw APIError.unauthorized
            }
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.serverError(statusCode: 0, message: nil)
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            let message = try? JSONDecoder().decode(APIErrorResponse.self, from: data).message
            throw APIError.serverError(statusCode: httpResponse.statusCode, message: message)
        }
        guard let text = String(data: data, encoding: .utf8) else {
            throw APIError.noData
        }
        return text
    }
}
