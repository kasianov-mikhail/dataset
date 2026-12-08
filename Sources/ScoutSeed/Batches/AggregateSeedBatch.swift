//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
@_spi(AggregateSeeding) import NativeConnector

struct AggregateSeedBatch {
    struct Cell: Hashable {
        let group: String
        let hour: Int
    }

    let entity: String
    let definition: AggregateSeedDefinition

    let week: Date
    let shards: Int
    var vectors: [AggregateSeedVector]

    var name: String { definition.name }
    var parts: Int { definition.parts }

    var expected: [Cell: Double] {
        var result: [Cell: Double] = [:]
        for vector in vectors {
            for (hour, value) in vector.hours {
                let key = Cell(group: vector.group, hour: hour)
                result[key] = result[key].map { definition.metric == .max ? max($0, value) : $0 + value } ?? value
            }
        }
        return result.filter { definition.field != nil || $0.value != 0 }
    }

    var partitionedVectors: [[AggregateSeedVector]] {
        if parts == 1 {
            return [vectors]
        }
        // Keep writes to large weekly directories in one part at a time.
        // Match ScoutDB's group routing; the store still computes its own keys.
        let grouped = Dictionary(grouping: vectors) { vector in
            vector.partition(in: parts)
        }
        return grouped.keys.sorted().map { grouped[$0, default: []] }
    }

    var writeBatches: some Sequence<ArraySlice<AggregateSeedVector>> {
        let step = parts > 1 ? 1_000 : 100

        return partitionedVectors.lazy.flatMap { vectors in
            stride(from: 0, to: vectors.count, by: step).lazy.map { offset in
                vectors[offset..<min(offset + step, vectors.count)]
            }
        }
    }

    var largestDirectoryBytes: Int {
        get throws {
            try partitionedVectors.map { vectors in
                try JSONEncoder().encode(Set(vectors.map(\.group)).sorted()).count
            }
            .max() ?? 0
        }
    }
}
