import SwiftUI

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
    }
}
