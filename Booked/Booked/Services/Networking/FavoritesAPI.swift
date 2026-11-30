//
//  FavoritesAPI.swift
//  Booked
//
//  Typed access to the authed /favorites endpoints. All calls require a bearer token.
//

import Foundation

struct FavoritesAPI {

    static let shared = FavoritesAPI()

    private let network: Network

    init(network: Network = .shared) {
        self.network = network
    }

    /// `GET /favorites` — the signed-in user's favorite rooms.
    func favorites(token: String) async throws -> [RoomDTO] {
        try await network.get("favorites", bearer: token)
    }

    /// `POST /favorites/:roomId` — adds a room to favorites (idempotent). Returns 204.
    func add(roomId: String, token: String) async throws {
        try await network.sendNoContent("favorites/\(roomId)", method: "POST", bearer: token)
    }

    /// `DELETE /favorites/:roomId` — removes a room from favorites. Returns 204.
    func remove(roomId: String, token: String) async throws {
        try await network.sendNoContent("favorites/\(roomId)", method: "DELETE", bearer: token)
    }
}
