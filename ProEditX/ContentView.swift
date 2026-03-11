//
//  ContentView.swift
//  ProEditX
//
//  Main TabView: Photo Editing, Video Editing, Cloud Projects.
//

import SwiftUI
import PhotosUI

struct ContentView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            PhotoEditTabView()
                .tabItem {
                    Label("Photo", systemImage: "photo.on.rectangle.angled")
                }
                .tag(0)

            VideoEditTabView()
                .tabItem {
                    Label("Video", systemImage: "video.fill")
                }
                .tag(1)

            CloudProjectsView()
                .tabItem {
                    Label("Cloud", systemImage: "icloud.fill")
                }
                .tag(2)
        }
        .tint(.accentColor)
    }
}

#Preview {
    ContentView()
}
