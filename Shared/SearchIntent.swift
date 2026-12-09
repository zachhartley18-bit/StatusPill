import AppIntents

/// Expanded-Island Search button: opens the launcher without opening Status Pill.
struct OpenSearchIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Search"
    static var openAppWhenRun = false

    func perform() async throws -> some IntentResult & OpensIntent {
        .result(opensIntent: OpenURLIntent(PillLink.launcher))
    }
}
