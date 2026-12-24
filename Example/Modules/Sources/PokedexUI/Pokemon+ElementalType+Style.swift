import PokedexCore
import SwiftUI

extension Pokemon.ElementalType {
    package var tint: Color {
        let degrees = slug.utf8.reduce(0) { ($0 * 31 + Int($1)) % 360 }
        return switch slug {
            case "water": .blue
            case "grass": .green
            case "fire": .orange
            case "electric": .yellow
            case "ice": .cyan
            case "poison": .purple
            case "psychic": .pink
            case "fighting": .red
            case "ghost": .indigo
            case "flying": .teal
            case "ground": .brown
            case "steel", "normal", "": .gray
            case "rock": Color(hue: 0.11, saturation: 0.62, brightness: 0.74)
            case "bug": Color(hue: 0.22, saturation: 0.84, brightness: 0.78)
            case "dragon": Color(hue: 0.69, saturation: 0.84, brightness: 0.96)
            case "fairy": Color(hue: 0.91, saturation: 0.54, brightness: 0.98)
            case "dark", "shadow": Color(hue: 0.72, saturation: 0.38, brightness: 0.61)
            case "stellar": .mint
            default:
                // Swift's Hasher is randomized per process. Keep new types stable across launches.
                Color(hue: Double(degrees) / 360, saturation: 0.72, brightness: 0.88)
        }
    }

    package var symbol: String {
        switch slug {
            case "water": "drop.fill"
            case "grass": "leaf.fill"
            case "fire": "flame.fill"
            case "electric": "bolt.fill"
            case "poison": "flask.fill"
            case "fighting": "figure.boxing"
            case "ghost": "moon.stars.fill"
            case "psychic": "eye.fill"
            case "steel": "shield.fill"
            case "dragon": "flame.circle.fill"
            case "normal": "circle.fill"
            case "ice": "snowflake"
            case "flying": "wind"
            case "bug": "ladybug.fill"
            case "dark", "shadow": "moon.fill"
            case "rock", "ground": "mountain.2.fill"
            case "fairy", "stellar": "sparkles"
            default: "circle.hexagongrid.fill"
        }
    }
}
