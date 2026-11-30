//
//  BookedEnvironment.swift
//  Booked
//
//  Environment configuration backed by Info.plist values (which come from the
//  Booked secrets xcconfig). Mirrors Uplift's `UpliftEnvironment` pattern.
//

import Foundation

enum BookedEnvironment {

    /// Keys read from Info.plist.
    enum Keys {
        static let apiURL = "BOOKED_API_URL"
    }

    /// Key-value pairs from Info.plist.
    private static let infoDict: [String: Any] = {
        guard let dict = Bundle.main.infoDictionary else {
            fatalError("Info.plist not found")
        }
        return dict
    }()

    /// The base URL of the Booked backend.
    ///
    /// Reads `BOOKED_API_URL` from Info.plist (injected from the Booked secrets xcconfig).
    /// Falls back to the local dev server in DEBUG so the app runs before secrets are wired up.
    static let baseURL: URL = {
        if let urlString = infoDict[Keys.apiURL] as? String,
           !urlString.isEmpty,
           let url = URL(string: urlString) {
            return url
        }

#if DEBUG
        return URL(string: "http://localhost:4000")!
#else
        fatalError("BOOKED_API_URL not found in Info.plist")
#endif
    }()
}
