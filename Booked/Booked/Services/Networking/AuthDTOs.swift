//
//  AuthDTOs.swift
//  Booked
//
//  Request/response shapes for the backend's /auth endpoints.
//

import Foundation

/// The signed-in user summary returned by /auth/login and /auth/refresh.
struct AuthUserDTO: Decodable {
    let id: String
    let netId: String
    let email: String
}

/// The token bundle returned by /auth/login and /auth/refresh.
struct AuthTokenResponse: Decodable {
    let accessToken: String
    let tokenType: String
    let expiresIn: Int
    let refreshToken: String
    let user: AuthUserDTO
}

struct LoginRequest: Encodable {
    let idToken: String
}

struct RefreshRequest: Encodable {
    let refreshToken: String
}

struct LogoutRequest: Encodable {
    let refreshToken: String
}
