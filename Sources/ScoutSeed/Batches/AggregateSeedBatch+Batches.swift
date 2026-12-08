//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
@_spi(AggregateSeeding) import NativeConnector

extension AggregateSeedBatch {
    static func batches(from input: AggregateSeedInput, week: Date, shards: Int, dailyDevices: Double, deviceGroups: Int) -> [AggregateSeedBatch] {
        let scale = dailyDevices / input.averageDailyDevices(in: week..<week.addingTimeInterval(604_800))

        return input.preparedEntries.flatMap { entry in
            entry.definitions.compactMap { definition in
                let builder = AggregateBatchBuilder(
                    entity: entry.entity,
                    isCrash: entry.isCrash,
                    definition: definition,
                    rows: entry.rows,
                    week: week,
                    shards: shards,
                    scale: scale,
                    deviceGroups: deviceGroups
                )

                return builder.batch
            }
        }
    }
}
