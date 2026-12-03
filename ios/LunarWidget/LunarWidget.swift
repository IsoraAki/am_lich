import SwiftUI
import WidgetKit

private let widgetAccent = Color(red: 173.0 / 255, green: 80.0 / 255, blue: 57.0 / 255)

private struct LunarEntry: TimelineEntry {
    let date: Date
    let day: Int
    let month: Int
    let leap: Bool
    let auspicious: Bool
    let weekday: String
    let solarDay: Int
    let solarMonth: Int
    let solarYear: Int
}

private struct LunarProvider: TimelineProvider {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!
        return value
    }

    private func entry(_ date: Date) -> LunarEntry {
        let parts = calendar.dateComponents([.year, .month, .day, .weekday], from: date)
        let utc = Calendar(identifier: .gregorian)
        var components = DateComponents()
        components.timeZone = TimeZone(secondsFromGMT: 0)
        components.year = parts.year
        components.month = parts.month
        components.day = parts.day
        let epochDay = Int(utc.date(from: components)!.timeIntervalSince1970 / 86400)
        let url = Bundle.main.url(forResource: "widget_months", withExtension: "csv")
        let content = url.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
        let row = content.split(separator: "\n")
            .map { $0.split(separator: ",").compactMap { Int($0) } }
            .last { $0.count == 3 && $0[0] <= epochDay }
        let supported = (1900...2199).contains(parts.year!)
        let day = supported ? row.map { epochDay - $0[0] + 1 } ?? 0 : 0
        let month = row?[1] ?? 1
        let branch = (epochDay + 2440589) % 12
        let spirit = ((branch - 2 * (month - 1)) % 12 + 12) % 12
        let weekdays = ["Chủ nhật", "Thứ Hai", "Thứ Ba", "Thứ Tư", "Thứ Năm", "Thứ Sáu", "Thứ Bảy"]
        return LunarEntry(
            date: date, day: day, month: month, leap: row?[2] == 1,
            auspicious: [0, 1, 4, 5, 7, 10].contains(spirit),
            weekday: weekdays[parts.weekday! - 1],
            solarDay: parts.day!, solarMonth: parts.month!, solarYear: parts.year!
        )
    }

    func placeholder(in context: Context) -> LunarEntry { entry(Date()) }

    func getSnapshot(in context: Context, completion: @escaping (LunarEntry) -> Void) {
        completion(entry(Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LunarEntry>) -> Void) {
        let now = Date()
        let start = calendar.startOfDay(for: now)
        let entries = (0..<8).map { offset in
            entry(offset == 0 ? now : calendar.date(byAdding: .day, value: offset, to: start)!)
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

private struct LunarWidgetView: View {
    let entry: LunarEntry

    var body: some View {
        VStack(spacing: 6) {
            Text(entry.weekday)
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            HStack(spacing: 6) {
                VStack(spacing: 1) {
                    Text("Âm lịch")
                        .font(.system(size: 10, weight: .medium))
                    Text(entry.day == 0 ? "—" : String(format: "%02d", entry.day))
                        .font(.system(size: 44, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                    Text(entry.day == 0 ? "1900–2199" : "Tháng \(entry.month)\(entry.leap ? " nhuận" : "")")
                        .font(.system(size: 11, weight: .medium))
                    if entry.day > 0 {
                        Text(entry.auspicious ? "Hoàng đạo" : "Hắc đạo")
                            .font(.system(size: 10))
                    }
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 1) {
                    Text("Dương lịch")
                        .font(.system(size: 10, weight: .medium))
                    Text(String(format: "%02d", entry.solarDay))
                        .font(.system(size: 44, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                    Text("Tháng \(entry.solarMonth)")
                        .font(.system(size: 11, weight: .medium))
                    Text(String(entry.solarYear))
                        .font(.system(size: 10))
                }
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .foregroundStyle(Color(red: 0.15, green: 0.19, blue: 0.22))
                .background(.white, in: ContainerRelativeShape())
            }
            .multilineTextAlignment(.center)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(widgetAccent, for: .widget)
        .widgetURL(URL(string: "amlich://today"))
    }
}

@main
struct LunarWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LunarWidget", provider: LunarProvider()) { entry in
            LunarWidgetView(entry: entry)
        }
        .configurationDisplayName("Âm Lịch")
        .description("Ngày âm lịch Việt Nam và ngày hoàng đạo, hắc đạo.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
