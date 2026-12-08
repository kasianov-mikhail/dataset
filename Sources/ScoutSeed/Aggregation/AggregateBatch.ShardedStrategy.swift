//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import ScoutDB

extension AggregateBatchBuilder {
    struct ShardedStrategy {
        let metric: Metric
        let hasField: Bool
        let shards: Int
        let scale: Double
        let groups: [String: [Int: Double]]

        var vectors: [AggregateSeedVector] {
            var vectors: [AggregateSeedVector] = []

            for key in groups.keys.sorted() {
                let hours = groups[key, default: [:]]

                for shard in 0..<shards {
                    let cells = hours.mapValues { value in
                        if metric == .max {
                            return value
                        } else if hasField {
                            return value * scale / Double(shards)
                        } else {
                            let count = Int((value * scale).rounded())

                            return Double(count / shards + (shard < count % shards ? 1 : 0))
                        }
                    }

                    vectors.append(AggregateSeedVector(group: key, shard: shard, hours: cells))
                }
            }

            return vectors
        }
    }
}
