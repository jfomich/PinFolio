import Foundation
import SwiftData

enum Rarity: String, Codable, CaseIterable, Identifiable {
    case common = "Common"
    case limited = "Limited"
    case oneOfOne = "1 of 1"

    var id: String { rawValue }
}

@Model
final class Pin {
    var name: String = ""
    var maker: String = ""
    var origin: String = ""          // where it was collected: con, event, shop, trade…
    var rarityRaw: String = Rarity.common.rawValue
    var notes: String = ""
    var isCollected: Bool = true     // false = on the hunt
    var dateAdded: Date = Date.now
    var dateCollected: Date?
    var sortIndex: Int = 0           // position in the binder
    var tilt: Double = 0             // stable hand-placed rotation, set once at creation

    @Attribute(.externalStorage) var stickerData: Data?    // die-cut sticker PNG (alpha)
    @Attribute(.externalStorage) var referenceData: Data?  // optional reference photo for hunts

    init(
        name: String,
        maker: String = "",
        origin: String = "",
        rarity: Rarity = .common,
        notes: String = "",
        isCollected: Bool = true,
        sortIndex: Int = 0
    ) {
        self.name = name
        self.maker = maker
        self.origin = origin
        self.rarityRaw = rarity.rawValue
        self.notes = notes
        self.isCollected = isCollected
        self.dateAdded = .now
        self.dateCollected = isCollected ? .now : nil
        self.sortIndex = sortIndex
        self.tilt = Double.random(in: -4...4)
    }

    var rarity: Rarity {
        get { Rarity(rawValue: rarityRaw) ?? .common }
        set { rarityRaw = newValue.rawValue }
    }
}
