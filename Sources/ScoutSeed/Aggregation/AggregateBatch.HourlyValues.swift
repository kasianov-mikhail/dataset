//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
@_spi(AggregateSeeding) import NativeConnector
import ScoutDB

extension AggregateBatchBuilder {
    struct HourlyValues {
        let rows: [[String: ScoutDB.RecordValue]]
        let definition: AggregateSeedDefinition
        let week: Date

        var groups: [String: [Int: Double]] {
            var groups: [String: [Int: Double]] = [:]

            for row in rows {
                guard case .date(let stamp) = row[definition.date], stamp >= week, stamp < week.addingTimeInterval(604_800) else {
                    continue
                }

                let key: String
                switch row[definition.group] {
                case .string(let value):
                    key = value
                case nil:
                    key = ""
                default:
                    preconditionFailure("Unsupported aggregate group type: \(definition.group)")
                }

                let value: Double
                if let field = definition.field {
                    switch row[field] {
                    case .int(let number):
                        value = Double(number)
                    case .double(let number):
                        value = number
                    default:
                        continue
                    }
                } else {
                    value = 1
                }

                let hour = Int(stamp.timeIntervalSince(week) / 3_600)
                if let previous = groups[key]?[hour] {
                    groups[key, default: [:]][hour] = definition.metric == .max ? max(previous, value) : previous + value
                } else {
                    groups[key, default: [:]][hour] = value
                }
            }

            return groups
        }
    }
}
