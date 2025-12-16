import Foundation

struct WeightEntry: Identifiable {
    let id = UUID()
    let date: Date
    let weight: Double
}

struct DayWeight: Identifiable {
    let id = UUID()
    let day: Date
    let weights: [WeightEntry]

    var highestWeight: WeightEntry? {
        weights.max { $0.weight < $1.weight }
    }

    var minWeight: Double? {
        weights.map(\.weight).min()
    }

    var maxWeight: Double? {
        weights.map(\.weight).max()
    }
}
