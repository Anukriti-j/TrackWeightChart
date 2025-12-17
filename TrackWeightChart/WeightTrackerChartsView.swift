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
    
    private let calendar = Calendar.current
    private let data = DayWeight.mockWeek()
    
    private var xDates: [Date] {
        data.map { calendar.startOfDay(for: $0.day) }
    }
    
    private var highestPerDay: [WeightEntry] {
        data.compactMap(\.highest)
    }
    
    private var latestPerDay: [WeightEntry] {
        data.compactMap(\.latest)
    }
    
    private var todayEntry: WeightEntry? {
        latestPerDay.first {
            calendar.isDate($0.date, inSameDayAs: Date())
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Chart {
                dayBackgroundBands
                todayIndicator
                //                highestWeightLine
                allWeightPoints
                latestWeightHighlight
                
                if let selectedDate {
                    RuleMark(x: .value("Selected", selectedDate))
                        .foregroundStyle(.white.opacity(0.6))
                        .lineStyle(.init(lineWidth: 1))
                }
            }
            .chartYScale(domain: 0...250)
            .chartXScale(
                domain:
                    xDates.first! ...
                calendar.date(byAdding: .day, value: 1,
                              to: max(xDates.last!,
                                      calendar.startOfDay(for: Date())))!
            )
            .chartYAxis { yAxis }
            .chartXAxis { xAxis }
            .overlay(alignment: .topLeading) {
                if let date = selectedDate,
                   let x = selectedX,
                   let entry = latestPerDay.first(where: {
                       calendar.isDate($0.date, inSameDayAs: date)
                   }) {
                    
                    Text("\(entry.weight, specifier: "%.1f") kg")
                        .font(.caption.bold())
                        .padding(8)
                        .background(.white.opacity(0.8))
                        .foregroundColor(.green)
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
                                    selectedX = value.location.x
                                    
                                    if let date: Date = proxy.value(atX: value.location.x),
                                       let entry = snappedEntry(for: date) {
                                        selectedDate = calendar.startOfDay(for: entry.date)
                                    }
                                }
                                .onEnded { _ in
                                    selectedDate = nil
                                    selectedX = nil
                                }
                        )
                }
            }
            .frame(height: 200)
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
            .foregroundStyle(.darkGreen.opacity(0.25))
        }
    }
    
    @ChartContentBuilder
    var latestWeightHighlight: some ChartContent {
        ForEach(latestPerDay) { entry in
            PointMark(x: .value("Day", calendar.startOfDay(for: entry.date)),
                      y: .value("Weigh", entry.weight)
            )
            .symbolSize(100)
            .foregroundStyle(Color.darkGreen)
            
            LineMark(
                x: .value("Day", calendar.startOfDay(for: entry.date)),
                y: .value("Weight", entry.weight)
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
        AxisMarks(values: .stride(by: .day)) { value in
            if let date = value.as(Date.self) {
                if !calendar.isDate(date, inSameDayAs: Date()) {
                    AxisGridLine()
                        .foregroundStyle(.gray.opacity(0.4))
                }
                
                
                //            AxisTick(length: 6)
                
                AxisValueLabel {
                    VStack(spacing: 2) {
                        Text(date, format: .dateTime.day())
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(.black)
                        
                        if calendar.component(.day, from: date) == calendar.component(.day, from: xDates.first!) {
                            Text(date, format: .dateTime.month(.abbreviated))
                                .font(.caption)
                                .textCase(.uppercase)
                                .foregroundStyle(.gray)
                        }
                    }
                }
            }
        }
    }
}

private extension WeeklyWeightChartView {
    
    private func snappedEntry(for date: Date) -> WeightEntry? {
        highestPerDay.min {
            abs($0.date.timeIntervalSince(date)) <
                abs($1.date.timeIntervalSince(date))
        }
    }
    
}

#Preview {
    WeightTrackerChartsView()
}
