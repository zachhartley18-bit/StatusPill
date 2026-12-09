import SwiftUI
import UIKit

@main
struct StatusPillApp: App {
    init() {
        Task { @MainActor in PillController.shared.resumeIfNeeded() }
    }

    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @ObservedObject private var pill = PillController.shared
    @State private var error: String?
    @State private var searchMode = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("Pill", value: pill.status)
                    LabeledContent("Location", value: pill.permission)
                }
                Section {
                    Button(pill.running ? "Restart pill" : "Start pill") {
                        Task {
                            do {
                                try await pill.restart()
                                error = nil
                            } catch {
                                self.error = error.localizedDescription
                            }
                        }
                    }
                    Button("Stop", role: .destructive) {
                        Task { await pill.stop() }
                    }
                } footer: {
                    Text(error ?? "Go to the Home Screen to see the pill. Don't swipe the app away in the app switcher, or updates stop.")
                }
                Section {
                    Link("Weather data by Open-Meteo.com", destination: URL(string: "https://open-meteo.com/")!)
                        .font(.footnote)
                }
            }
            .navigationTitle("Status Pill")
        }
        .preferredColorScheme(.dark)
        .overlay {
            // Compact search tap: stay black while handing off to the launcher.
            if searchMode { Color.black.ignoresSafeArea() }
        }
        .onOpenURL { url in
            // Only reached if iOS delivers the search tap to this app instead of the launcher.
            guard url.scheme == PillLink.launcher.scheme || url.host == PillLink.search.host else { return }
            searchMode = true
            handOff()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { searchMode = false }
        }
    }

    /// iOS only lets the frontmost app open links, so wait until we are active.
    private func handOff() {
        Task { @MainActor in
            for _ in 0..<30 where UIApplication.shared.applicationState != .active {
                try? await Task.sleep(nanoseconds: 50_000_000)
            }
            if await !UIApplication.shared.open(PillLink.launcher) { searchMode = false }
        }
    }
}
