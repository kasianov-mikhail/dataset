//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import CryptoKit
import Foundation
import Testing
@_spi(AggregateSeeding) import NativeConnector
@testable import ScoutSeed

@Test func vectorBatchOrderMatchesProfileVersion() throws {
    let week = try #require(ISO8601DateFormatter().date(from: "2026-11-30T00:00:00Z"))
    let input = AggregateSeedInput(in: week..<week.addingTimeInterval(604_800), startingAt: week.addingTimeInterval(-604_800))
    let batches = AggregateSeedBatch.batches(from: input, week: week, shards: 8, dailyDevices: 100_000, deviceGroups: 750)
    var digest = SHA256()

    for batch in batches {
        digest.update(data: Data("\(batch.entity)|\(batch.name)|\(batch.shards)|\(batch.parts)\n".utf8))
        for vectors in batch.writeBatches {
            digest.update(data: Data("batch\n".utf8))
            for vector in vectors {
                digest.update(data: Data("\(vector.group)|\(vector.shard)\n".utf8))
            }
        }
    }

    let expectedByVersion = [2: "2743d45cddf787945a4432c0467e10d8c98dcf3cfd5b008682db21b2d0f3ef01"]
    let expected = try #require(expectedByVersion[profileVersion])
    let actual = digest.finalize().map { String(format: "%02x", $0) }.joined()
    #expect(actual == expected)
}
