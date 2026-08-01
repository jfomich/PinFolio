import SwiftUI

/// PinFolio's look: a kraft backing-card world (binder pages, plastic pockets)
/// hit with saturated hard-enamel colors. Grails get brass, because pins are brass.
enum Theme {
    static let paper = Color(red: 0.96, green: 0.93, blue: 0.86)      // kraft backing card
    static let paperDark = Color(red: 0.88, green: 0.83, blue: 0.73)  // binder ring strip
    static let ink = Color(red: 0.16, green: 0.15, blue: 0.20)        // deep navy ink
    static let inkSoft = Color(red: 0.44, green: 0.42, blue: 0.48)
    static let raspberry = Color(red: 0.88, green: 0.21, blue: 0.42)  // enamel accent
    static let brass = Color(red: 0.80, green: 0.58, blue: 0.16)
}

extension Rarity {
    var color: Color {
        switch self {
        case .common: Color(red: 0.10, green: 0.58, blue: 0.55)   // enamel teal
        case .limited: Color(red: 0.44, green: 0.32, blue: 0.88)  // ultraviolet
        case .oneOfOne: Theme.brass
        }
    }

    var gradient: LinearGradient {
        switch self {
        case .oneOfOne:
            LinearGradient(
                colors: [Color(red: 1.0, green: 0.78, blue: 0.28), Color(red: 0.86, green: 0.52, blue: 0.10)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        default:
            LinearGradient(colors: [color, color.opacity(0.82)], startPoint: .top, endPoint: .bottom)
        }
    }

    var icon: String {
        switch self {
        case .common: "circle.inset.filled"
        case .limited: "sparkles"
        case .oneOfOne: "crown.fill"
        }
    }

    /// Confetti palette for the collect celebration.
    var confetti: [Color] {
        switch self {
        case .common: [color, .mint, Theme.raspberry, .white]
        case .limited: [color, .pink, .purple, .white]
        case .oneOfOne: [Theme.brass, .orange, .yellow, .white]
        }
    }

    var flavor: String {
        switch self {
        case .common: "A solid pull!"
        case .limited: "Limited run — nice grab!"
        case .oneOfOne: "A true grail. Legendary!"
        }
    }
}

struct RarityBadge: View {
    let rarity: Rarity
    var compact = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: rarity.icon)
            Text(rarity.rawValue.uppercased())
        }
        .font(.system(size: compact ? 10 : 12, weight: .heavy, design: .rounded))
        .foregroundStyle(.white)
        .padding(.horizontal, compact ? 8 : 10)
        .padding(.vertical, compact ? 4 : 6)
        .background(rarity.gradient, in: Capsule())
        .shadow(color: rarity.color.opacity(0.4), radius: 4, y: 2)
    }
}

struct StatChip: View {
    let count: Int
    let label: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Text("\(count)").font(.headline)
            Text(label).font(.caption)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Capsule().fill(color.opacity(0.12)))
    }
}
