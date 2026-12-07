//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
@_spi(AggregateSeeding) import NativeConnector

private let batchSize = 100

extension Checkpoint {
    mutating func seed(output: SeedOutput?, pilotOnly: Bool) async throws {
        let period = SeedPeriod(ending: end)
        var cursor = 0

        if let output {
            cursor = try await seedControls(period: period, output: output, pilotOnly: pilotOnly)
            if pilotOnly {
                return
            }
        }

        try await seedWeeklyVectors(period: period, output: output, startingAt: cursor)
    }

    private mutating func seedControls(period: SeedPeriod, output: SeedOutput, pilotOnly: Bool) async throws -> Int {
        if !pilotVerified {
            let start = period.start
            let records = AggregateSeedInput(in: start..<start.addingDay(7), startingAt: period.origin)
            let batches = records.batches(week: start, shards: 2, dailyDevices: 100_000, deviceGroups: 0)

            guard var pilot = batches.first(where: { $0.shards > 1 }), let group = pilot.vectors.first?.group else {
                throw SeedError.missingMultiShardPilotGroup
            }

            pilot.vectors = pilot.vectors.filter { $0.group == group }
            let pending = pilot

            try await retried { try await output.destination.write(pending) }
            try await retried { try await output.destination.verify(pending) }

            pilotVerified = true
            try save(to: output.journal)
            print("Verified multi-shard pilot through ScoutDB series.")
        }

        guard !pilotOnly else {
            return 0
        }

        var cursor = 0

        // Control entries can update earlier cohorts. Finish them before
        // replacing any vectors with the synthetic profile.
        for monday in period.mondays {
            let control = AggregateSeedInput(
                in: monday..<min(period.end, monday.addingDay()),
                startingAt: period.origin
            )

            for offset in stride(from: 0, to: control.count, by: batchSize) {
                let records = control[offset..<min(offset + batchSize, control.count)]
                try await writeBatch(at: cursor, journal: output.journal) {
                    try await retried { try await output.destination.writeControls(records) }
                }
                cursor += 1
            }
        }

        return cursor
    }

    private mutating func seedWeeklyVectors(period: SeedPeriod, output: SeedOutput?, startingAt firstBatch: Int) async throws {
        let mondays = period.mondays
        var cursor = firstBatch
        var total = 0

        for (index, monday) in mondays.enumerated() {
            let upper = min(period.end, monday.addingDay(7))
            let records = AggregateSeedInput(
                in: monday..<min(period.end, upper.addingDay(35)),
                startingAt: period.origin
            )

            let isPeakWeek = index == mondays.count - 2
            let shards = isPeakWeek ? 16 : index >= mondays.count - 5 ? 8 : 2

            let batches = records.batches(
                week: monday,
                shards: shards,
                dailyDevices: 100_000,
                deviceGroups: isPeakWeek ? 125_000 : 0
            )

            let vectorCount = batches.reduce(0) { $0 + $1.vectors.count }
            let largestDirectory = try batches.map { try $0.largestDirectoryBytes() }.max() ?? 0

            guard largestDirectory < 1_000_000 else {
                throw SeedError.weeklyDirectoryExceedsRecordLimit
            }

            total += vectorCount
            print("\(monday.formatted(.iso8601))  \(shards) shards  \(vectorCount) vectors  \(largestDirectory) bytes in largest group directory")

            guard let output else {
                continue
            }

            for batch in batches {
                for vectors in batch.partitionedVectors {
                    let step = batch.parts > 1 ? 1_000 : batchSize
                    for offset in stride(from: 0, to: vectors.count, by: step) {
                        try await writeBatch(at: cursor, journal: output.journal) {
                            let end = min(offset + step, vectors.count)

                            for requestStart in stride(from: offset, to: end, by: 200) {
                                var chunk = batch
                                chunk.vectors = Array(vectors[requestStart..<min(requestStart + 200, end)])
                                let pending = chunk
                                try await retried { try await output.destination.write(pending) }
                            }
                        }
                        cursor += 1
                    }
                }
            }
        }

        print("100k DAU profile | \(total) vectors")
    }
}
