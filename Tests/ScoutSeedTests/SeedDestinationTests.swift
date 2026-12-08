//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import ScoutDBTesting
import Testing
@_spi(AggregateSeeding) import NativeConnector
@testable import ScoutSeed

@Test func aggregateSeedReadsThroughScoutDB() async throws {
    let destination = SeedDestination(database: InMemoryDatabase())
    try await destination.prepare(owner: "seed-test")
    try await destination.prepare(owner: "seed-test")

    let week = try #require(ISO8601DateFormatter().date(from: "2026-11-30T00:00:00Z"))
    let input = AggregateSeedInput(in: week..<week.addingTimeInterval(86_400), startingAt: week)
    let batches = AggregateSeedBatch.batches(from: input, week: week, shards: 8, dailyDevices: 100_000, deviceGroups: 0)
    var batch = try #require(batches.first { $0.shards == 8 })
    let group = try #require(batch.vectors.first?.group)
    batch.vectors = batch.vectors.filter { $0.group == group }

    #expect(batch.vectors.count == 8)
    try await destination.write(batch)
    try await destination.write(batch)
    try await destination.verify(batch)

    await #expect(throws: (any Error).self) {
        try await destination.prepare(owner: "another-seed")
    }
}
