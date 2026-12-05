import SwiftUI

@main
struct GuiwuApp: App {
    @StateObject private var store = ItemStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}
