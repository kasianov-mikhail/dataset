//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
@_spi(AggregateSeeding) import NativeConnector
import ScoutDB

struct AggregateBatchBuilder {
    let entity: String
    let isCrash: Bool
    let definition: AggregateSeedDefinition
    let rows: [[String: ScoutDB.RecordValue]]
    let week: Date
    let shards: Int
    let scale: Double
    let deviceGroups: Int

    private var isScopedDevice: Bool {
        definition.isScopedDevice
    }

    private var isDevice: Bool {
        isScopedDevice || definition.group == "device_id"
    }

    var batch: AggregateSeedBatch? {
        guard let vectors else {
            return nil
        }

        return AggregateSeedBatch(
            entity: entity,
            definition: definition,
            week: week,
            shards: isDevice ? 1 : shards,
            vectors: vectors
        )
    }

    private var vectors: [AggregateSeedVector]? {
        let groups = HourlyValues(
            rows: rows,
            definition: definition,
            week: week
        )
        .groups

        guard !groups.isEmpty else {
            return nil
        }

        if !isDevice {
            return ShardedStrategy(
                metric: definition.metric,
                hasField: definition.field != nil,
                shards: shards,
                scale: scale,
                groups: groups
            )
            .vectors
        } else if isCrash {
            return DeviceStrategy(
                target: min(deviceGroups, groups.count * 10),
                isScopedDevice: isScopedDevice,
                groups: groups
            )
            .vectors
        } else {
            return DeviceStrategy(
                target: deviceGroups,
                isScopedDevice: isScopedDevice,
                groups: groups
            )
            .vectors
        }
    }
}
