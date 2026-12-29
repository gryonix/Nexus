import Foundation

enum ReadingAge {
    static func text(of date: Date, now: Date = Date()) -> String {
        let seconds = now.timeIntervalSince(date)
        if seconds < 90 { return UIL10n.string("just now") }
        return date.formatted(date: .omitted, time: .shortened)
    }
}
