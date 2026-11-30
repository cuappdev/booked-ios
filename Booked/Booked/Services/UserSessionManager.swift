//
//  UserSessionManager.swift
//  Booked
//
//  Owns the Booked session: access/refresh tokens and the signed-in user, persisted in
//  the Keychain. Modeled on Uplift's UserSessionManager, but decoupled from Google Sign-In
//  — callers pass a Google ID token to `login(idToken:)`; obtaining it lives in the UI layer.
//

import Foundation
import Observation
import OSLog

@MainActor
@Observable
final class UserSessionManager {

    static let shared = UserSessionManager()

    // MARK: Keychain keys

    private enum Key {
        static let accessToken = "accessToken"
        static let refreshToken = "refreshToken"
        static let userId = "userId"
        static let netId = "netId"
        static let email = "email"
        static let displayName = "displayName"
    }

    // MARK: Published session state

    private(set) var accessToken: String? {
        didSet { persist(accessToken, forKey: Key.accessToken) }
    }
    private(set) var refreshToken: String? {
        didSet { persist(refreshToken, forKey: Key.refreshToken) }
    }
    private(set) var userId: String? {
        didSet { persist(userId, forKey: Key.userId) }
    }
    private(set) var netId: String? {
        didSet { persist(netId, forKey: Key.netId) }
    }
    private(set) var email: String? {
        didSet { persist(email, forKey: Key.email) }
    }
    /// The user's name from Google (the backend only returns netId/email). Used for the greeting.
    private(set) var displayName: String? {
        didSet { persist(displayName, forKey: Key.displayName) }
    }

    var isSignedIn: Bool { accessToken != nil && refreshToken != nil }

    private let api: AuthAPI
    private let keychain = KeychainManager.shared

    // MARK: Init

    init(api: AuthAPI = .shared) {
        self.api = api
        self.accessToken = keychain.get(forKey: Key.accessToken)
        self.refreshToken = keychain.get(forKey: Key.refreshToken)
        self.userId = keychain.get(forKey: Key.userId)
        self.netId = keychain.get(forKey: Key.netId)
        self.email = keychain.get(forKey: Key.email)
        self.displayName = keychain.get(forKey: Key.displayName)
    }

    // MARK: Session lifecycle

    /// Exchanges a Google ID token for a Booked session and stores it. `displayName` comes from
    /// the Google profile (the backend doesn't return a name) and is kept only if non-nil, so a
    /// token refresh — which has no profile — doesn't wipe it.
    func login(idToken: String, displayName: String? = nil) async throws {
        let response = try await api.login(idToken: idToken)
        apply(response)
        if let displayName { self.displayName = displayName }
    }

    /// Refreshes the session using the stored refresh token. Returns the new access token.
    @discardableResult
    func refreshSession() async throws -> String {
        guard let refreshToken else {
            throw APIError.server(status: 401, message: "No refresh token")
        }
        let response = try await api.refresh(refreshToken: refreshToken)
        apply(response)
        return response.accessToken
    }

    /// Runs an authed request with the current access token, transparently refreshing once on a
    /// 401 and retrying. If the refresh itself fails, the session is cleared (app returns to login).
    func authorizedRequest<T>(_ perform: (String) async throws -> T) async throws -> T {
        guard let token = accessToken else {
            throw APIError.server(status: 401, message: "Not signed in")
        }
        do {
            return try await perform(token)
        } catch APIError.server(let status, _) where status == 401 {
            do {
                let newToken = try await refreshSession()
                return try await perform(newToken)
            } catch {
                clear()
                throw error
            }
        }
    }

    /// On launch, validates a stored session by refreshing it. Only clears the session when the
    /// server explicitly rejects the refresh token (401/403); keeps it on offline/transient errors.
    func restoreSession() async {
        guard isSignedIn else { return }
        do {
            try await refreshSession()
        } catch APIError.server(let status, _) where status == 401 || status == 403 {
            Logger.services.log("Stored session rejected (\(status)); signing out.")
            clear()
        } catch {
            Logger.services.log("Session restore deferred (offline/transient): \(error.localizedDescription)")
        }
    }

    /// Invalidates the refresh token server-side (best effort) and clears local session.
    func logout() async {
        if let refreshToken {
            do {
                try await api.logout(refreshToken: refreshToken)
            } catch {
                Logger.services.error("Logout request failed: \(error.localizedDescription)")
            }
        }
        clear()
    }

    // MARK: Helpers

    private func apply(_ response: AuthTokenResponse) {
        accessToken = response.accessToken
        refreshToken = response.refreshToken
        userId = response.user.id
        netId = response.user.netId
        email = response.user.email
    }

    private func clear() {
        accessToken = nil
        refreshToken = nil
        userId = nil
        netId = nil
        email = nil
        displayName = nil
    }

    private func persist(_ value: String?, forKey key: String) {
        if let value {
            keychain.save(value, forKey: key)
        } else {
            keychain.delete(forKey: key)
        }
    }
}
