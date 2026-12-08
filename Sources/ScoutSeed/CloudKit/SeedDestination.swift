//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
@_spi(AggregateSeeding) import NativeConnector
@_spi(AggregateSeeding) import ScoutDB

struct SeedDestination {
    private let controls: AggregateSeedDestination
    private let store: EntityStore

    init(database: any CloudDatabase) {
        let registry = SchemaRegistry(database: database)
        let store = EntityStore(database: database, registry: registry)

        self.controls = AggregateSeedDestination(database: database, registry: registry, store: store)
        self.store = store
    }

    func prepare(owner: String) async throws {
        try await controls.prepare(owner: owner)
    }

    func writeControls(_ input: AggregateSeedInput) async throws {
        try await controls.writeControls(input)
    }

    func write(_ batch: AggregateSeedBatch) async throws {
        try await store.seedAggregate(
            entity: batch.entity,
            aggregate: batch.name,
            week: batch.week,
            shardCount: batch.shards,
            vectors: batch.vectors.map(\.storeInput)
        )
    }

    func verify(_ batch: AggregateSeedBatch) async throws {
        let points = try await store.query(batch.entity).series(
            batch.definition.field,
            metric: batch.definition.metric,
            group: batch.definition.group,
            range: batch.week..<batch.week.addingTimeInterval(604_800)
        )

        let actual = Dictionary(
            uniqueKeysWithValues: points.map {
                (AggregateSeedBatch.Cell(group: $0.group, hour: Int($0.date.timeIntervalSince(batch.week) / 3_600)), $0.value)
            }
        )

        let expected = batch.expected
        guard actual.count == expected.count else {
            throw SeedError.pilotMismatch
        }

        let matches = expected.allSatisfy { key, value in
            actual[key].map { abs($0 - value) <= max(1, abs(value)) * 1e-10 } ?? false
        }
        guard matches else {
            throw SeedError.pilotMismatch
        }
    }
}
