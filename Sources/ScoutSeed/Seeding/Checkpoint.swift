//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
@_spi(AggregateSeeding) import NativeConnector

struct Checkpoint: Codable {
    let owner: UUID
    let end: Date
    var next = 0
    var pilotVerified = false
    var profileVersion: Int?

    func save(to journal: URL) throws {
        try JSONEncoder().encode(self).write(to: journal, options: .atomic)
    }

    mutating func writeBatch(at cursor: Int, journal: URL, write: () async throws -> Void) async throws {
        guard cursor >= next else {
            return
        }

        try await write()
        next = cursor + 1
        try save(to: journal)
        if next.isMultiple(of: 25) {
            print("Confirmed \(next) batches")
        }
    }
}

struct SeedOutput {
    let destination: AggregateSeedDestination
    let journal: URL
}
