//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
@_spi(AggregateSeeding) import NativeConnector

extension AggregateBatchBuilder {
    struct DeviceStrategy {
        let target: Int
        let isScopedDevice: Bool
        let groups: [String: [Int: Double]]

        var vectors: [AggregateSeedVector] {
            let keys = groups.keys.sorted()

            guard !keys.isEmpty else {
                return []
            }

            var vectors = keys.map { key in
                AggregateSeedVector(
                    group: key,
                    shard: 0,
                    hours: groups[key, default: [:]]
                )
            }

            for index in 0..<max(0, target - keys.count) {
                let template = keys[index % keys.count]
                let device = "10000000-0000-4000-8000-\(String(format: "%012d", index))"

                if isScopedDevice {
                    let key = AggregateSeedInput.scopedDeviceKey(device, matching: template)
                    let vector = AggregateSeedVector(
                        group: key,
                        shard: 0,
                        hours: groups[template, default: [:]]
                    )
                    vectors.append(vector)
                } else {
                    let vector = AggregateSeedVector(
                        group: device,
                        shard: 0,
                        hours: groups[template, default: [:]]
                    )
                    vectors.append(vector)
                }
            }

            return vectors
        }
    }
}
