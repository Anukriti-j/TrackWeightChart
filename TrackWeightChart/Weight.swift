import Foundation

struct WeightEntry: Identifiable {
    let id = UUID()
    let date: Date
    let weight: Double
}

struct DayWeight: Identifiable {
    let id = UUID()
    let day: Date // This is the start of the day
    let entries: [WeightEntry]

    var highest: WeightEntry? {
        entries.max(by: { $0.weight < $1.weight })
    }
    
    // Find the min/max weight for the vertical range bars
    var minWeight: Double? {
        entries.min(by: { $0.weight < $1.weight })?.weight
    }
    
    var maxWeight: Double? {
        entries.max(by: { $0.weight < $1.weight })?.weight
    }
}

extension DayWeight {
    static func mockWeek() -> [DayWeight] {
        let calendar = Calendar.current
        let today = Date()

        return (0..<7).map { offset in
            let day = calendar.date(byAdding: .day, value: -offset, to: today)!
            let count = Int.random(in: 1...3)

            let entries = (0..<count).map { i in
                WeightEntry(
                    date: calendar.date(byAdding: .minute, value: i * 40, to: day)!,
                    weight: Double.random(in: 0...100)
                )
            }

            return DayWeight(
                day: calendar.startOfDay(for: day),
                entries: entries
            )
        }
        .reversed() // Ensure dates are in ascending order
    }
}
