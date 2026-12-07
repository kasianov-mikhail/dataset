//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Testing
@testable import ScoutSeed

@Test func legacyJournalRequiresAnUnstartedImport() throws {
    let directory = try makeJournalDirectory()
    defer { try? FileManager.default.removeItem(at: directory) }

    let journal = directory.appending(path: "profile-v1.json")
    let owner = UUID()
    let end = Date(timeIntervalSinceReferenceDate: 0)
    var legacy = Checkpoint(owner: owner, end: end)
    try legacy.save(to: journal)

    let upgraded = try journal.checkpoint
    #expect(upgraded.owner == owner)
    #expect(upgraded.end == end)
    #expect(upgraded.next == 0)
    #expect(upgraded.profileVersion != nil)
    #expect(try readCheckpoint(journal).profileVersion == upgraded.profileVersion)

    legacy.next = 1
    try legacy.save(to: journal)
    let original = try Data(contentsOf: journal)

    do {
        _ = try journal.checkpoint
        Issue.record("A partially imported legacy journal must be rejected.")
    } catch SeedError.incompatibleCheckpoint {
        #expect(try Data(contentsOf: journal) == original)
    }
}

@Test func resumeSkipsCompletedBatchesAndReplaysInterruptedBatch() async throws {
    let directory = try makeJournalDirectory()
    defer { try? FileManager.default.removeItem(at: directory) }

    let journal = directory.appending(path: "profile-v1.json")
    var checkpoint = try journal.checkpoint
    var writes: [String] = []

    try await checkpoint.writeBatch(at: 0, journal: journal) {
        writes.append("batch 0")
    }

    do {
        try await checkpoint.writeBatch(at: 1, journal: journal) {
            writes.append("batch 1 part 1")
            throw InterruptedWrite.failed
        }
        Issue.record("The batch write must propagate a failed part.")
    } catch InterruptedWrite.failed {
        #expect(checkpoint.next == 1)
        let saved = try readCheckpoint(journal)
        #expect(saved.next == 1)
    }

    var resumed = try journal.checkpoint
    try await resumed.writeBatch(at: 0, journal: journal) {
        Issue.record("A confirmed batch must be skipped on resume.")
    }
    try await resumed.writeBatch(at: 1, journal: journal) {
        writes.append("batch 1 part 1")
        let saved = try readCheckpoint(journal)
        #expect(saved.next == 1)
        writes.append("batch 1 part 2")
    }

    #expect(writes == ["batch 0", "batch 1 part 1", "batch 1 part 1", "batch 1 part 2"])
    #expect(resumed.next == 2)
    #expect(try readCheckpoint(journal).next == 2)
}

private enum InterruptedWrite: Error {
    case failed
}

private func makeJournalDirectory() throws -> URL {
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
    return directory
}

private func readCheckpoint(_ journal: URL) throws -> Checkpoint {
    try JSONDecoder().decode(Checkpoint.self, from: Data(contentsOf: journal))
}
