//
//  AuthAPI.swift
//  Booked
//
//  Typed access to the backend's /auth endpoints.
//

import Foundation

struct AuthAPI {

    static let shared = AuthAPI()

    private let network: Network

    init(network: Network = .shared) {
        self.network = network
    }

    /// Exchanges a Google ID token for Booked access + refresh tokens.
    func login(idToken: String) async throws -> AuthTokenResponse {
        try await network.send("auth/login", method: "POST", body: LoginRequest(idToken: idToken))
    }

    /// Exchanges a refresh token for a fresh token bundle. The old refresh token is invalidated.
    func refresh(refreshToken: String) async throws -> AuthTokenResponse {
        try await network.send("auth/refresh", method: "POST", body: RefreshRequest(refreshToken: refreshToken))
    }

    /// Invalidates a refresh token server-side. Returns 204.
    func logout(refreshToken: String) async throws {
        try await network.sendNoContent("auth/logout", method: "POST", body: LogoutRequest(refreshToken: refreshToken))
    }
}
