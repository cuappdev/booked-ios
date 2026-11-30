//
//  BookedEnvironment.swift
//  Booked
//
//  Environment configuration backed by Info.plist values (which come from the
//  Booked secrets xcconfig). Mirrors Uplift's `UpliftEnvironment` pattern.
//

import Foundation

enum BookedEnvironment {

    /// Keys read from Info.plist. DEBUG builds hit dev, Release builds hit prod.
    enum Keys {
#if DEBUG
        static let baseURL = "BOOKED_DEV_URL"
#else
        static let baseURL = "BOOKED_PROD_URL"
#endif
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
    /// Reads the dev/prod URL from Info.plist (injected from `BookedSecrets/Keys.xcconfig`).
    /// Falls back to the local dev server in DEBUG so the app runs before the xcconfig is wired up.
    static let baseURL: URL = {
        if let urlString = infoDict[Keys.baseURL] as? String,
           !urlString.isEmpty,
           let url = URL(string: urlString) {
            return url
        }

#if DEBUG
        return URL(string: "http://localhost:4000")!
#else
        fatalError("\(Keys.baseURL) not found in Info.plist")
#endif
    }()
}
