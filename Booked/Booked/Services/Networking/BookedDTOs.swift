//
//  BookedDTOs.swift
//  Booked
//
//  Decodable types mirroring the Booked backend JSON. Kept separate from the app's
//  view models so the wire format can change without touching UI code.
//

import Foundation

/// Mirrors a room object from `GET /rooms`.
struct RoomDTO: Decodable {
    let id: String
    let source: String
    let sourceId: String
    let slug: String
    let title: String
    let description: String?
    let reservationUrl: String?
    let imageUrl: String?
    let sourceUrl: String?
    let spaceTypes: [String]
    let reservationType: String
    let soundLevels: [String]
    let activities: [String]
    let amenities: [String]
    let audiences: [String]
    let accessible: Bool
    let support: [String]
    // Dates are decoded as raw strings; the UI doesn't use them yet.
    let sourceUpdatedAt: String?
    let lastSyncedAt: String?
    let libraryId: String?
}

/// Mirrors a library (building) object from `GET /libraries`.
struct LibraryDTO: Decodable {
    let id: String
    let sourceId: String
    let name: String
    let slug: String
    let address: String?
    let mapUrl: String?
    let hoursUrl: String?
    let phone: String?
    let email: String?
    let imageUrl: String?
    let websiteUrl: String?
}
