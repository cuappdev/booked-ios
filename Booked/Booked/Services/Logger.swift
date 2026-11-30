//
//  Logger.swift
//  Booked
//
//  Booked's logging system, following Uplift's `Logger` extension pattern.
//

import OSLog

extension Logger {

    /// The logger's subsystem.
    private static let subsystem = Bundle.main.bundleIdentifier ?? "Booked"

    /// Logs related to data such as decoding errors and parsing issues.
    static let data = Logger(subsystem: subsystem, category: "data")

    /// Logs related to services such as network calls.
    static let services = Logger(subsystem: subsystem, category: "services")
}
