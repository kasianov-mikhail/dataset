//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

enum SeedError: LocalizedError {
    case invalidArguments
    case cannotOpenCheckpointLock
    case checkpointInUse
    case fullImportAlreadyStarted
    case incompatibleCheckpoint
    case missingDevelopmentEntitlements(containerID: String)
    case missingMultiShardPilotGroup
    case pilotMismatch
    case weeklyDirectoryExceedsRecordLimit

    var errorDescription: String? {
        switch self {
        case .invalidArguments:
            "Usage: scout-seed build <Development container> | --dry-run | [--pilot] --container <fresh Development container>"
        case .cannotOpenCheckpointLock:
            "Cannot open the local checkpoint lock."
        case .checkpointInUse:
            "Another seed process is using this checkpoint."
        case .fullImportAlreadyStarted:
            "The full import has already started in this container."
        case .incompatibleCheckpoint:
            "The checkpoint contains a partially loaded older seed profile."
        case .missingDevelopmentEntitlements(let containerID):
            "A signed macOS executable with CloudKit Development entitlement for \(containerID) is required."
        case .missingMultiShardPilotGroup:
            "The pilot has no group with multiple shards."
        case .pilotMismatch:
            "The pilot did not read back the expected hourly totals."
        case .weeklyDirectoryExceedsRecordLimit:
            "A weekly group directory exceeds the CloudKit record limit."
        }
    }
}
