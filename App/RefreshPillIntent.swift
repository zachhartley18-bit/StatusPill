import AppIntents

struct RefreshPillIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Refresh Status Pill"
    static var description = IntentDescription("Restarts the status pill so it doesn't expire.")

    @MainActor
    func perform() async throws -> some IntentResult {
        try await PillController.shared.restart()
        return .result()
    }
}

struct PillShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: RefreshPillIntent(),
            phrases: ["Refresh \(.applicationName)"],
            shortTitle: "Refresh Status Pill",
            systemImageName: "arrow.clockwise"
        )
    }
}
