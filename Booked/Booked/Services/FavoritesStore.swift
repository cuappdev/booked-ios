//
//  FavoritesStore.swift
//  Booked
//
//  Created by Alyssa Wang on 10/28/26.
//

import Foundation
import Observation
import OSLog

/// Single source of truth for which rooms the user has favorited.
/// Shared by Home and Profile so a heart tapped on one screen shows up on the other.
///
/// Backed by the authed /favorites endpoints: `load()` pulls the server's list, and `toggle`
/// updates optimistically then syncs in the background (reverting if the call fails). A local
/// UserDefaults copy keeps the UI instant and survives launches offline.

@Observable
final class FavoritesStore {

    private(set) var ids: [Int]

    private let defaults: UserDefaults
    private let storageKey = "favoriteLibraryIDs"
    private let api: FavoritesAPI
    private let session: UserSessionManager

    init(
        ids: [Int]? = nil,
        defaults: UserDefaults = .standard,
        api: FavoritesAPI = .shared,
        session: UserSessionManager = .shared
    ) {
        self.defaults = defaults
        self.api = api
        self.session = session
        self.ids = ids ?? (defaults.array(forKey: storageKey) as? [Int] ?? [])
    }

    var recentlyAddedFirst: [Int] {
        ids.reversed()
    }

    func contains(_ library: Library) -> Bool {
        ids.contains(library.id)
    }

    /// Pulls the signed-in user's favorites from the backend and replaces the local list.
    @MainActor
    func load() async {
        guard session.isSignedIn else { return }
        do {
            let rooms = try await session.authorizedRequest { try await self.api.favorites(token: $0) }
            ids = rooms.compactMap { Int($0.sourceId) }
            save()
        } catch {
            Logger.data.error("Favorites load failed: \(error.localizedDescription)")
        }
    }

    func toggle(_ library: Library) {
        let wasFavorite = ids.contains(library.id)
        // Optimistic local update so the heart responds instantly.
        if wasFavorite {
            ids.removeAll { $0 == library.id }
        } else {
            ids.append(library.id)
        }
        save()

        // Sample data has no backend UUID, so it stays local only.
        guard let roomId = library.roomId else { return }
        Task { @MainActor in
            await self.syncToggle(adding: !wasFavorite, roomId: roomId, libraryId: library.id, wasFavorite: wasFavorite)
        }
    }

    @MainActor
    private func syncToggle(adding: Bool, roomId: String, libraryId: Int, wasFavorite: Bool) async {
        do {
            try await session.authorizedRequest { token in
                if adding {
                    try await self.api.add(roomId: roomId, token: token)
                } else {
                    try await self.api.remove(roomId: roomId, token: token)
                }
            }
        } catch {
            Logger.data.error("Favorite toggle failed; reverting: \(error.localizedDescription)")
            // Roll back the optimistic change.
            if wasFavorite {
                if !ids.contains(libraryId) { ids.append(libraryId) }
            } else {
                ids.removeAll { $0 == libraryId }
            }
            save()
        }
    }

    private func save() {
        defaults.set(ids, forKey: storageKey)
    }
}
