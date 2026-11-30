//
//  APIError.swift
//  Booked
//

import Foundation

/// An error surfaced by the Booked networking layer.
enum APIError: LocalizedError {
    /// The response wasn't a valid HTTP response.
    case invalidResponse
    /// The server responded with a non-2xx status, optionally with an `error` message body.
    case server(status: Int, message: String?)
    /// The response body couldn't be decoded into the expected type.
    case decoding(Error)
    /// The request never completed (no network, timeout, etc.).
    case transport(Error)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "The server returned an invalid response."
        case .server(let status, let message):
            return message ?? "Server error (\(status))."
        case .decoding:
            return "Couldn't read the server's response."
        case .transport(let error):
            return error.localizedDescription
        }
    }
}
