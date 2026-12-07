//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

struct SeedPeriod {
    let start: Date
    let end: Date

    private static let weeks = 13

    init(ending end: Date) {
        var calendar = Calendar.utc
        calendar.firstWeekday = 2

        let week = calendar.dateInterval(of: .weekOfYear, for: end)!.start
        self.start = week.addingDay(-7 * (Self.weeks - 1))
        self.end = end
    }

    var origin: Date {
        start.addingDay(-35)
    }

    var mondays: [Date] {
        (0..<Self.weeks).map { start.addingDay(7 * $0) }
    }
}

extension Date {
    func addingDay(_ days: Int = 1) -> Date {
        addingTimeInterval(Double(days) * 86_400)
    }
}
