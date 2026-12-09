import ActivityKit
import Foundation

struct PillAttributes: ActivityAttributes {
    enum Kind: String, Codable, Hashable { case weather, anchor }
    var kind: Kind

    struct ContentState: Codable, Hashable {
        var temperature: Int?
        var condition: String
        var updated: Date   // when the weather was fetched
    }
}

enum PillLink {
    static let home = URL(string: "statuspill://home")!
}
