import SwiftUI
import Charts

struct WeightTrackerChartsView: View {
    enum Range: String {
        case week = "W"
        case month = "M"
    }
    
    @State private var selectedRange: Range = .week
    
    var body: some View {
        VStack {
            WeeklyWeightChartView()
                .padding()
            
            Picker("Range", selection: $selectedRange) {
                Text("W").tag(Range.week)
                Text("M").tag(Range.month)
            }
            .pickerStyle(.segmented)
            .frame(width: 80)
            .controlSize(.small)
            
        }
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.82, green: 0.88, blue: 0.82))
        )
        .padding()
    }
}

struct WeeklyWeightChartView: View {
    @State private var selectedEntry: WeightEntry?
    @State private var selectedLocation: CGPoint?
    
    private let calendar = Calendar.current
    private let data = DayWeight.mockWeek()
    
    private var highestPerDay: [WeightEntry] {
        data.compactMap(\.highest)
    }
    
    private var todayEntry: WeightEntry? {
        highestPerDay.last
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Chart {
                dayBackgroundBands
                allWeightPoints
                highestWeightLine
                todayIndicator
                
                if let entry = selectedEntry {
                    RuleMark(x: .value("Selected", entry.date))
                        .foregroundStyle(.white.opacity(0.6))
                        .lineStyle(.init(lineWidth: 1, dash: [4]))
                    
                    PointMark(
                        x: .value("Selected", entry.date),
                        y: .value("Weight", entry.weight)
                    )
                    .symbolSize(140)
                    .foregroundStyle(.white)
                }
                
            }
            .chartYScale(domain: 0...250)
            .chartXScale(
                domain:
                    data.first!.day ...
                calendar.date(byAdding: .day, value: 1, to: data.last!.day)!
            )
            .chartYAxis { yAxis }
            .chartXAxis { xAxis }
            .chartOverlay { proxy in
                GeometryReader { geo in
                    Rectangle()
                        .fill(Color.clear)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged({ value in
                                    let location = value.location
                                    selectedLocation = location
                                    
                                    if let date: Date = proxy.value(atX: location.x),
                                       let closest = nearestEntry(to: date) {
                                        selectedEntry = closest
                                    }
                                })
                                .onEnded { _ in
                                    selectedEntry = nil
                                }
                        )
                }
            }
            .overlay(alignment: .topLeading) {
                if let entry = selectedEntry, let location = selectedLocation {
                    VStack(spacing: 4) {
                        Text("\(entry.weight, specifier: "%.1f") kg")
                            .font(.caption.bold())
                        Text(entry.date, format: .dateTime.day())
                            .font(.caption2)
                    }
                    .padding(8)
                    .background(.black.opacity(0.8))
                    .foregroundColor(.white)
                    .cornerRadius(8)
                    .offset(x: location.x - 40, y: 10)
                }
            }
            .frame(height: 200)
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
            
            Text(monthTitle)
                .font(.caption)
                .textCase(.uppercase)
                .foregroundColor(.secondary)
                .padding(.horizontal, 12)
        }
        .frame(maxWidth: .infinity)
    }
}

private extension WeeklyWeightChartView {
    
    @ChartContentBuilder
    var dayBackgroundBands: some ChartContent {
        ForEach(data) { day in
            if
                let min = day.minWeight,
                let max = day.maxWeight
            {
                RectangleMark(
                    x: .value("Day", day.day),
                    yStart: .value("Min", min),
                    yEnd: .value("Max", max)
                )
                .cornerRadius(6)
                .foregroundStyle(.green.opacity(0.15))
            }
        }
    }
    
    
    @ChartContentBuilder
    var allWeightPoints: some ChartContent {
        ForEach(data) { day in
            ForEach(day.entries) { entry in
                PointMark(
                    x: .value("Day", day.day),
                    y: .value("Weight", entry.weight)
                )
                .symbolSize(60)
                .foregroundStyle(.green.opacity(0.25))
            }
        }
    }
    
    @ChartContentBuilder
    var highestWeightLine: some ChartContent {
        ForEach(highestPerDay) { entry in
            PointMark(
                x: .value("Day", calendar.startOfDay(for: entry.date)),
                y: .value("Weight", entry.weight)
            )
            .symbolSize(80)
            .foregroundStyle(.green)
            LineMark(
                x: .value("Day", calendar.startOfDay(for: entry.date)),
                y: .value("Weight", entry.weight)
            )
            .lineStyle(.init(lineWidth: 4))
            .foregroundStyle(.green)
        }
    }
    
    @ChartContentBuilder
    var todayIndicator: some ChartContent {
        if let entry = todayEntry {
            
            // Vertical rule (Today – X axis)
            RuleMark(
                x: .value("Today", calendar.startOfDay(for: entry.date))
            )
            .lineStyle(.init(dash: [4]))
            .foregroundStyle(.white.opacity(0.5))
            
            // Horizontal rule (Today – Y axis)
            RuleMark(
                y: .value("Today Weight", entry.weight)
            )
            .lineStyle(.init(dash: [4]))
            .foregroundStyle(.white.opacity(0.4))
            
            // Glow layer
            PointMark(
                x: .value("Today", calendar.startOfDay(for: entry.date)),
                y: .value("Weight", entry.weight)
            )
            .symbolSize(260)
            .foregroundStyle(.green.opacity(0.25))
            
            // Main point
            PointMark(
                x: .value("Today", calendar.startOfDay(for: entry.date)),
                y: .value("Weight", entry.weight)
            )
            .symbolSize(120)
            .foregroundStyle(.green)
            .shadow(color: .green.opacity(0.6), radius: 14)
            
        }
    }
    
}

private extension WeeklyWeightChartView {
    
    var yAxis: some AxisContent {
        AxisMarks(position: .trailing, values: [0, 40, 80, 120]) { value in
            AxisGridLine()
                .foregroundStyle(.gray.opacity(0.15))
            
            AxisValueLabel {
                if let v = value.as(Int.self) {
                    Text("\(v)")
                        .font(.caption)
                        .padding(.leading, 12)
                }
            }
        }
    }
    
    var xAxis: some AxisContent {
        AxisMarks(values: data.map(\.day)) { value in
            if let date = value.as(Date.self) {
                
                if !calendar.isDate(date, inSameDayAs: Date()) {
                    AxisGridLine()
                        .foregroundStyle(.gray.opacity(0.5))
                }
                
                AxisValueLabel(anchor: .center) {
                    Text(date, format: .dateTime.day())
                        .font(.caption)
                        .fontWeight(.bold)
                }
            }
        }
    }
    
}

private extension WeeklyWeightChartView {
    private var monthTitle: String {
        guard let firstDate = data.first?.day else { return "" }
        return firstDate.formatted(.dateTime.month(.abbreviated))
    }
    
    private func nearestEntry(to date: Date) -> WeightEntry? {
        highestPerDay.min {
            abs($0.date.timeIntervalSince(date)) <
                abs($1.date.timeIntervalSince(date))
        }
    }
}

#Preview {
    WeightTrackerChartsView()
}
