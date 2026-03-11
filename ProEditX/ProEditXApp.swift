//
//  ProEditXApp.swift
//  ProEditX
//
//  Professional photo and video editor — non-destructive, AI-powered, cloud sync.
//

import SwiftUI

@main
struct ProEditXApp: App {
    @StateObject private var authService = SupabaseAuthService.shared
    @StateObject private var iapManager = IAPManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authService)
                .environmentObject(iapManager)
        }
    }
}
