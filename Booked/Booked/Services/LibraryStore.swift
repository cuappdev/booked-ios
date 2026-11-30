//
//  LibraryStore.swift
//  Booked
//
//  Single source of truth for the study spaces loaded from the backend.
//  Shared (like `FavoritesStore` and `FilterStore`) so every screen shows the same
//  rooms and a room favorited on one screen resolves on the others.
//

import Foundation
import Observation
import OSLog

@MainActor
@Observable
final class LibraryStore {

    private(set) var libraries: [Library]
    private(set) var isLoading = false
    private(set) var loadError: String?

    private let api: BookedAPI

    init(libraries: [Library] = [], api: BookedAPI = .shared) {
        self.libraries = libraries
        self.api = api
    }

    /// Loads once; no-op if rooms are already loaded or a load is in flight.
    func loadIfNeeded() async {
        guard libraries.isEmpty, !isLoading else { return }
        await load()
    }

    /// Fetches study spaces from the backend, replacing the current list.
    func load() async {
        isLoading = true
        loadError = nil
        do {
            libraries = try await api.studySpaces()
        } catch {
            loadError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            Logger.data.error("Failed to load study spaces: \(error.localizedDescription)")
        }
        isLoading = false
    }
}
