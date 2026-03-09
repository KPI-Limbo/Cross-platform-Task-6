//
//  Task6App.swift
//  Task6
//
//  Created by Максим Гайдук on 3/8/26.
//

import SwiftUI

@main
struct Task6App: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
#if os(macOS)
        .defaultSize(width: 1280, height: 920)
#endif
    }
}
