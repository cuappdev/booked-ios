//
//  BookedApp.swift
//  Booked
//
//  Created by jiwon jeong on 9/9/26.
//

import GoogleSignIn
import SwiftUI

@main
struct BookedApp: App {
    @State private var session = UserSessionManager.shared

    var body: some Scene {
        WindowGroup {
            Group {
                if session.isSignedIn {
                    ContentView()
                } else {
                    LoginView()
                }
            }
            .onOpenURL { url in
                GIDSignIn.sharedInstance.handle(url)
            }
            .task {
                await session.restoreSession()
            }
        }
    }
}
