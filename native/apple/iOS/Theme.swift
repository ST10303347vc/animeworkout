import SwiftUI
import UIKit
import LimitBreakCore

enum LBTheme {
    static let background = Color(hex: "#09131F")
    static let deepBackground = Color(hex: "#060E17")
    static let surface = Color(hex: "#122131")
    static let surfaceElevated = Color(hex: "#0E1C2A")
    static let inputBackground = Color(hex: "#0A1723")
    static let border = Color(hex: "#243646")
    static let textPrimary = Color.white
    static let textSecondary = Color(hex: "#A9BAC8")
    static let textMuted = Color(hex: "#7F95A6")

    static let crimson = Color(hex: "#A7E5D1")
    static let cyan = Color(hex: "#A7E5D1")
    static let gold = Color(hex: "#D9BE83")
    static let emerald = Color(hex: "#8DCBB7")
    static let purple = Color(hex: "#AFADD0")
    static let indigo = Color(hex: "#6366f1")

    static func levelColor(for level: Int) -> Color {
        if level <= 4 { return Color(hex: "#8DCBB7") }
        if level <= 8 { return Color(hex: "#3b82f6") }
        if level <= 12 { return Color(hex: "#f59e0b") }
        if level <= 15 { return Color(hex: "#ef4444") }
        return Color(hex: "#9333ea")
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b, a: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b, a) = ((int >> 16) & 0xff, (int >> 8) & 0xff, int & 0xff, 255)
        case 8:
            (r, g, b, a) = ((int >> 24) & 0xff, (int >> 16) & 0xff, (int >> 8) & 0xff, int & 0xff)
        default:
            (r, g, b, a) = (255, 255, 255, 255)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }
}

extension Pillar {
    var color: Color {
        Color(hex: accentHex)
    }
}

extension TaskScope {
    var color: Color {
        pillar?.color ?? LBTheme.textSecondary
    }

    var displayName: String {
        pillar?.displayName ?? "General"
    }
}

@MainActor
enum LBHaptics {
    static func selection(enabled: Bool) {
        guard enabled else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium, enabled: Bool) {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    static func notify(_ type: UINotificationFeedbackGenerator.FeedbackType, enabled: Bool) {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
}

struct LBCardModifier: ViewModifier {
    var borderColor: Color = LBTheme.border
    var backgroundColor: Color = LBTheme.surface
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(backgroundColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            )
    }
}

extension View {
    func lbCard(border: Color = LBTheme.border, background: Color = LBTheme.surface, cornerRadius: CGFloat = 16) -> some View {
        modifier(LBCardModifier(borderColor: border, backgroundColor: background, cornerRadius: cornerRadius))
    }
}

// Presentation tiers describe existing avatar levels; they grant no extra XP.
enum EvolutionTier: Int, CaseIterable {
    case ember, vanguard, warlord, titan

    static func at(level: Int) -> EvolutionTier {
        EvolutionTier(rawValue: min(3, max(0, (level - 1) / 4))) ?? .ember
    }
    var title: String {
        switch self {
        case .ember: return "Ember"
        case .vanguard: return "Vanguard"
        case .warlord: return "Warlord"
        case .titan: return "Titan"
        }
    }
    var firstLevel: Int { rawValue * 4 + 1 }
    var lastLevel: Int { firstLevel + 3 }
    var color: Color {
        switch self {
        case .ember: return Color(hex: "#A7E5D1")
        case .vanguard: return Color(hex: "#8DBDE5")
        case .warlord: return Color(hex: "#D9BE83")
        case .titan: return Color(hex: "#C7B4ED")
        }
    }
}

// Cosmetic collection derives from earned levels and never writes reward state.
enum EvolutionCollectible {
    private static let names = [
        "Sun pendant", "Scout satchel", "Training staff", "Practice blade",
        "Scout sword", "Steel bracers", "Sun spear", "Dawn shield",
        "Storm greatsword", "Rift axe", "Twin fangs", "Thunder hammer",
        "Runic blade", "Dragon claws", "Eclipse blades", "Solar wings"
    ]
    static func name(for level: Int) -> String {
        names[min(names.count - 1, max(0, level - 1))]
    }
}
