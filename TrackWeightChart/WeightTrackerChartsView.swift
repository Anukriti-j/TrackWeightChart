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
            Spacer()
            WeeklyWeightChartView()
                .padding()
            
            Picker("Range", selection: $selectedRange) {
                Text("W").tag(Range.week)
                Text("M").tag(Range.month)
            }
            .pickerStyle(.segmented)
            .frame(width: 80)
            .controlSize(.small)
            .padding()
            
        }
        .background(Color(red: 0.82, green: 0.88, blue: 0.82))
    }
}

struct WeeklyWeightChartView: View {
    @State private var selectedDate: Date?
    @State private var selectedX: CGFloat?
    
    private let hitRadius: CGFloat = 10
    private let calendar = Calendar.current
    private let data = DayWeight.mockWeek()
    
    private var xDates: [Date] {
        data.map { calendar.startOfDay(for: $0.day) }
    }
    
    private var tickDates: [Date] {
        xDates.sorted()
    }
    
    private var highestPerDay: [WeightEntry] {
        data.compactMap(\.highest)
    }
    
    private var latestPerDay: [WeightEntry] {
        data.compactMap(\.latest)
    }
    
    private var latestPerDayNormalized: [(date: Date, entry: WeightEntry)] {
        latestPerDay.map {
            (calendar.startOfDay(for: $0.date), $0)
        }
    }
    
    private var todayEntry: WeightEntry? {
        latestPerDay.first {
            calendar.isDate($0.date, inSameDayAs: Date())
        }
    }
    
    var body: some View {
        let firstDay = calendar.startOfDay(for: xDates.min()!)
        let lastDay = calendar.startOfDay(for: xDates.max()!)
        let start = firstDay
        let end = calendar.date(byAdding: .day, value: 1, to: lastDay)!
        
        VStack(alignment: .leading, spacing: 0) {
            Chart {
                dayBackgroundBands
                allWeightPoints
                todayIndicator
                //                highestWeightLine
                latestWeightHighlight
                
                if let selectedDate {
                    RuleMark(x: .value("Selected", selectedDate))
                        .foregroundStyle(.darkGreen.opacity(0.2))
                        .lineStyle(.init(lineWidth: 1))
                }
            }
            .chartYScale(domain: 0...250)
            .chartXScale(domain: start ... end)
            .chartYAxis { yAxis }
            .chartXAxis { xAxis }
            .overlay(alignment: .topLeading) {
                if let date = selectedDate,
                   let x = selectedX,
                   let entry = latestPerDayNormalized.first(where: { $0.date == date })?.entry {
                    
                    Text("\(entry.weight, specifier: "%.1f") kg")
                        .font(.caption.bold())
                        .padding(8)
                        .background(.white.opacity(0.8))
                        .foregroundColor(.darkGreen)
                        .cornerRadius(8)
                        .position(x: x, y: 12
                        )
                }
            }
            .chartOverlay { proxy in
                GeometryReader { geo in
                    Rectangle()
                        .fill(Color.clear)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    let touch = value.location
                                    
                                    // Find nearest latest entry by X distance first
                                    guard let entry = nearestLatestEntry(to: touch.x, proxy: proxy) else {
                                        selectedDate = nil
                                        selectedX = nil
                                        return
                                    }
                                    
                                    let entryDay = calendar.startOfDay(for: entry.date)
                                    let entryPoint = CGPoint(
                                        x: proxy.position(forX: entryDay) ?? .infinity,
                                        y: proxy.position(forY: entry.weight) ?? .infinity
                                    )
                                    
                                    // Require proximity in both axes
                                    let dx = abs(touch.x - entryPoint.x)
                                    let dy = abs(touch.y - entryPoint.y)
                                    
                                    guard dx <= hitRadius && dy <= hitRadius else {
                                        selectedDate = nil
                                        selectedX = nil
                                        return
                                    }
                                    
                                    selectedDate = entryDay
                                    selectedX = entryPoint.x
                                }
                                .onEnded { _ in
                                    selectedDate = nil
                                    selectedX = nil
                                }
                        )
                }
            }
            .frame(height: 350)
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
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
                    x: .value("Day", calendar.startOfDay(for: day.day)),
                    yStart: .value("Min", min),
                    yEnd: .value("Max", max)
                )
                .cornerRadius(2)
                .foregroundStyle(.green.opacity(0.15))
            }
        }
    }
    
    
    @ChartContentBuilder
    var allWeightPoints: some ChartContent {
        ForEach(data) { day in
            ForEach(day.entries) { entry in
                PointMark(
                    x: .value("Day", calendar.startOfDay(for: entry.date)),
                    y: .value("Weight", entry.weight)
                )
                .symbolSize(80)
                .foregroundStyle(.darkGreen.opacity(0.25))
            }
        }
    }
    
    //    @ChartContentBuilder
    //    var highestWeightLine: some ChartContent {
    //        ForEach(highestPerDay) { entry in
    //            PointMark(
    //                x: .value("Day", calendar.startOfDay(for: entry.date)),
    //                y: .value("Weight", entry.weight)
    //            )
    //            .symbolSize(80)
    //            .foregroundStyle(.green)
    //            LineMark(
    //                x: .value("Day", calendar.startOfDay(for: entry.date)),
    //                y: .value("Weight", entry.weight)
    //            )
    //            .lineStyle(.init(lineWidth: 4))
    //            .foregroundStyle(.green)
    //        }
    //    }
    //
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
            .foregroundStyle(.white.opacity(0.5))
        }
    }
    
    @ChartContentBuilder
    var latestWeightHighlight: some ChartContent {
        ForEach(latestPerDayNormalized.sorted(by: { $0.date < $1.date }), id: \.date) { item in
            PointMark(x: .value("Day", item.date),
                      y: .value("Weigh", item.entry.weight)
            )
            .symbolSize(100)
            .foregroundStyle(Color.darkGreen)
            
            LineMark(
                x: .value("Day", item.date),
                y: .value("Weight", item.entry.weight)
            )
            .lineStyle(.init(lineWidth: 4))
            .foregroundStyle(Color.darkGreen)
        }
    }
}

private extension WeeklyWeightChartView {
    
    var yAxis: some AxisContent {
        AxisMarks(position: .trailing, values: [0, 40, 80, 120]) { value in
            AxisGridLine()
                .foregroundStyle(.gray.opacity(0.15))
            
            //            AxisTick(length: 6)
            
            AxisValueLabel {
                if let v = value.as(Int.self) {
                    Text("\(v)")
                        .font(.system(size: 12))
                        .foregroundStyle(.black)
                }
            }
        }
    }
    
    var xAxis: some AxisContent {
        AxisMarks(preset: .aligned, position: .automatic, values: tickDates) { value in
            if let date = value.as(Date.self) {
                if !calendar.isDate(date, inSameDayAs: Date()) {
                    AxisGridLine()
                        .foregroundStyle(.gray.opacity(0.4))
                }

                AxisValueLabel {
                    VStack(spacing: 2) {
                        Text(date, format: .dateTime.day())
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(.black)

                        if let firstTickDate = tickDates.first, calendar.isDate(date, inSameDayAs: firstTickDate) {
                            Text(date, format: .dateTime.month(.abbreviated))
                                .font(.caption)
                                .textCase(.uppercase)
                                .foregroundStyle(.gray)
                                .padding(.leading, 14)
                        }
                    }
                }
            }
        }
    }
}

private extension WeeklyWeightChartView {
    
    private func nearestLatestEntry(
        to locationX: CGFloat,
        proxy: ChartProxy
    ) -> WeightEntry? {
        
        latestPerDay.min { lhs, rhs in
            let lhsX = proxy.position(forX: calendar.startOfDay(for: lhs.date)) ?? .infinity
            let rhsX = proxy.position(forX: calendar.startOfDay(for: rhs.date)) ?? .infinity
            return abs(lhsX - locationX) < abs(rhsX - locationX)
        }
    }
    
    private func snappedEntry(for date: Date) -> Date? {
        latestPerDayNormalized.min {
            abs($0.date.timeIntervalSince(date)) <
                abs($1.date.timeIntervalSince(date))
        }?.date
    }
}

#Preview {
    WeightTrackerChartsView()
}
