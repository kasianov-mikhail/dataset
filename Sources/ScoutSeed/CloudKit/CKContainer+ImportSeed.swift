//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import CloudKit
import Darwin
import Foundation
@_spi(AggregateSeeding) import NativeConnector

extension CKContainer {
    func importSeed(pilotOnly: Bool) async throws {
        guard let containerID = containerIdentifier else {
            throw SeedError.invalidArguments
        }

        try verifyEntitlements(containerID: containerID)

        let directory = URL.applicationSupportDirectory.appending(path: "ScoutAggregateSeed/\(containerID)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let journal = directory.appending(path: "profile-v1.json")
        let lock = open(directory.appending(path: "lock").path, O_CREAT | O_RDWR, S_IRUSR | S_IWUSR)

        guard lock >= 0 else {
            throw SeedError.cannotOpenCheckpointLock
        }
        defer {
            close(lock)
        }
        guard flock(lock, LOCK_EX | LOCK_NB) == 0 else {
            throw SeedError.checkpointInUse
        }

        var checkpoint = try journal.checkpoint

        guard !pilotOnly || checkpoint.next == 0 else {
            throw SeedError.fullImportAlreadyStarted
        }

        try await verifySeedAccount()
        let database = SeedDestination.Database(base: publicCloudDatabase)
        let destination = SeedDestination(database: database)

        try await retried {
            try await destination.prepare(owner: checkpoint.owner.uuidString)
        }

        let output = SeedOutput(destination: destination, journal: journal)

        try await checkpoint.seed(output: output, pilotOnly: pilotOnly)
    }
}
