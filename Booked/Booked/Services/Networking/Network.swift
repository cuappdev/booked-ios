//
//  Network.swift
//  Booked
//
//  A lightweight REST client for the Booked backend. The Booked analog of Uplift's
//  Apollo-based `Network`, adapted for a JSON/REST backend using async/await.
//

import Foundation
import OSLog

final class Network {

    /// Shared client pointed at the configured base URL.
    static let shared = Network()

    private let session: URLSession
    private let baseURL: URL
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    private init(baseURL: URL = BookedEnvironment.baseURL) {
        let configuration = URLSessionConfiguration.default
        // Seconds with no data before a request gives up, so a dead network fails fast.
        configuration.timeoutIntervalForRequest = Constants.Networking.requestTimeout
        self.session = URLSession(configuration: configuration)
        self.baseURL = baseURL
    }

    // MARK: - Public requests

    /// Performs a GET and decodes the JSON body into `T`.
    func get<T: Decodable>(_ path: String, as type: T.Type = T.self, bearer: String? = nil) async throws -> T {
        let data = try await send(path, method: "GET", body: Optional<Int>.none, bearer: bearer)
        return try decode(data, from: path)
    }

    /// Performs a request with a JSON body and decodes the JSON response into `T`.
    func send<Body: Encodable, T: Decodable>(
        _ path: String,
        method: String,
        body: Body?,
        bearer: String? = nil,
        as type: T.Type = T.self
    ) async throws -> T {
        let data = try await send(path, method: method, body: body, bearer: bearer)
        return try decode(data, from: path)
    }

    /// Performs a request expecting no response body (e.g. a 204).
    @discardableResult
    func sendNoContent<Body: Encodable>(
        _ path: String,
        method: String,
        body: Body? = Optional<Int>.none,
        bearer: String? = nil
    ) async throws -> Void {
        _ = try await send(path, method: method, body: body, bearer: bearer)
    }

    // MARK: - Core

    private func send<Body: Encodable>(
        _ path: String,
        method: String,
        body: Body?,
        bearer: String?
    ) async throws -> Data {
        let url = baseURL.appendingPathComponent(path)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let bearer {
            request.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try encoder.encode(body)
        }

        Logger.services.log("\(method) \(url.absoluteString)")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            Logger.services.error("Transport error for \(path): \(error.localizedDescription)")
            throw APIError.transport(error)
        }

        guard let http = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200..<300).contains(http.statusCode) else {
            let message = (try? decoder.decode(ErrorBody.self, from: data))?.error
            Logger.services.error("Server \(http.statusCode) for \(path): \(message ?? "no message")")
            throw APIError.server(status: http.statusCode, message: message)
        }

        return data
    }

    private func decode<T: Decodable>(_ data: Data, from path: String) throws -> T {
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            Logger.data.error("Decoding failed for \(path): \(error.localizedDescription)")
            throw APIError.decoding(error)
        }
    }

    /// The backend's error envelope, e.g. `{ "error": "Room not found" }`.
    private struct ErrorBody: Decodable {
        let error: String?
    }
}
