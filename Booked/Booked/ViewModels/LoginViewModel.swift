//
//  LoginViewModel.swift
//  Booked
//
//  Drives Google Sign-In, then hands the Google ID token to the session manager.
//

import GoogleSignIn
import Observation
import OSLog
import UIKit

@MainActor
@Observable
final class LoginViewModel {

    var isSigningIn = false
    var errorMessage: String?

    private let session: UserSessionManager

    init(session: UserSessionManager = .shared) {
        self.session = session
    }

    func signIn() async {
        guard let presenting = Self.topViewController() else {
            errorMessage = "Couldn't present sign-in."
            return
        }

        isSigningIn = true
        errorMessage = nil
        defer { isSigningIn = false }

        do {
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenting)
            guard let idToken = result.user.idToken?.tokenString else {
                errorMessage = "No Google ID token was returned."
                return
            }
            let profile = result.user.profile
            Logger.services.log(
                "Google profile — given: \(profile?.givenName ?? "nil"), name: \(profile?.name ?? "nil"), email: \(profile?.email ?? "nil")"
            )
            let displayName = Self.displayName(from: profile)
            try await session.login(idToken: idToken, displayName: displayName)
        } catch let error as GIDSignInError where error.code == .canceled {
            // User backed out of the Google sheet — not an error.
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            Logger.services.error("Sign-in failed: \(error.localizedDescription)")
        }
    }

    /// Picks the friendliest name Google gave us: given name, then the first word of the full name,
    /// then a capitalized version of the email's local part. Nil only if Google returned nothing.
    private static func displayName(from profile: GIDProfileData?) -> String? {
        if let given = profile?.givenName, !given.isEmpty { return given }
        if let name = profile?.name, let first = name.split(separator: " ").first { return String(first) }
        if let email = profile?.email, let local = email.split(separator: "@").first {
            return local.prefix(1).uppercased() + local.dropFirst()
        }
        return nil
    }

    /// The frontmost view controller to present the Google sheet from.
    private static func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .first { $0.activationState == .foregroundActive } as? UIWindowScene
        var top = scene?.keyWindow?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}
