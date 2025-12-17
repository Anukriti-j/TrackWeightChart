import SwiftUI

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

#Preview {
    WeightTrackerChartsView()
}
