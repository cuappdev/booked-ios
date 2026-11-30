//
//  BookedAPI.swift
//  Booked
//
//  Typed access to the Booked backend endpoints, plus mapping from wire DTOs to the
//  app's `Library` view model.
//

import Foundation

struct BookedAPI {

    static let shared = BookedAPI()

    private let network: Network

    init(network: Network = .shared) {
        self.network = network
    }

    /// `GET /libraries` — all library buildings.
    func libraries() async throws -> [LibraryDTO] {
        try await network.get("libraries")
    }

    /// `GET /rooms` — all rooms.
    func rooms() async throws -> [RoomDTO] {
        try await network.get("rooms")
    }

    /// Fetches rooms and their libraries concurrently, then resolves each room's library
    /// name (the list endpoint only returns `libraryId`) into the app's `Library` model.
    func studySpaces() async throws -> [Library] {
        async let roomsTask = rooms()
        async let librariesTask = libraries()
        let (rooms, libraries) = try await (roomsTask, librariesTask)

        let namesByID = Dictionary(uniqueKeysWithValues: libraries.map { ($0.id, $0.name) })
        return rooms.map { room in
            Library(dto: room, libraryName: room.libraryId.flatMap { namesByID[$0] })
        }
    }
}
