import SwiftUI
import Charts

struct WeeklyChartView: View {
    
    let calendar = Calendar.current
    let today = Date()
    
    var last7Days: [Date] {
        (0..<7)
            .map { calendar.date(byAdding: .day, value: -$0, to: today)! }
            .reversed()
    }
    
    var weekData: [DayWeight] {
        last7Days.map { day in
            let count = Int.random(in: 0...3)
            let weights = (0..<count).map { i in
                WeightEntry(
                    date: calendar.date(byAdding: .minute, value: i * 30, to: day)!,
                    weight: Double.random(in: 50...70)
                )
            }
            return DayWeight(day: day, weights: weights)
        }
    }
    
    var highestWeights: [WeightEntry] {
        weekData
            .compactMap { $0.highestWeight }
            .sorted { $0.date > $1.date }
    }
    
    var body: some View {
        Chart {
//            ForEach(weekData) { day in
//                if let min = day.minWeight,
//                   let max = day.maxWeight {
//                    
//                    AreaMark(
//                        x: .value("Day", day.day),
//                        yStart: .value("Min", min),
//                        yEnd: .value("Max", max)
//                    )
//                }
//            }

            ForEach(weekData.flatMap(\.weights)) { entry in
                PointMark(
                    x: .value("Day", calendar.startOfDay(for: entry.date)),
                    y: .value("Weight", entry.weight)
                )
                .symbolSize(60)
                .foregroundStyle(.blue)
            }
            
            ForEach(highestWeights) { entry in
                PointMark(
                    x: .value("Day", calendar.startOfDay(for: entry.date)),
                    y: .value("Weight", entry.weight)
                )
                .symbolSize(60)
                .foregroundStyle(.green)
                
                LineMark(
                    x: .value("Day", calendar.startOfDay(for: entry.date)),
                    y: .value("Weight", entry.weight)
                )
                .interpolationMethod(.linear)
                .foregroundStyle(.red)
            }
        }
        .chartXScale(domain: last7Days.first!...last7Days.last!)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day))
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) { value in
                AxisGridLine()
                AxisTick()
                AxisValueLabel(
                    format: .dateTime.weekday(.short),
                    centered: true
                )
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing) { value in
                AxisGridLine()
                AxisTick()
                AxisValueLabel {
                    if let weight = value.as(Double.self) {
                        Text("\(Int(weight))")
                    }
                }
            }
        }

        .frame(width: 250, height: 400, alignment: .center)
        
    }
}

#Preview {
    WeeklyChartView()
}
