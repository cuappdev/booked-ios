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
            let displayName = result.user.profile?.givenName ?? result.user.profile?.name
            try await session.login(idToken: idToken, displayName: displayName)
        } catch let error as GIDSignInError where error.code == .canceled {
            // User backed out of the Google sheet — not an error.
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            Logger.services.error("Sign-in failed: \(error.localizedDescription)")
        }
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
