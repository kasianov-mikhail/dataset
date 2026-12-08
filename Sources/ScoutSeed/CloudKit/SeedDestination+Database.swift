//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import CloudKit
import ScoutDB

extension SeedDestination {
    struct Database: CloudDatabase {
        let base: CKDatabase

        func records(matching query: CKQuery, desiredKeys: [String]?, resultsLimit: Int) async throws -> QueryPage {
            try await base.records(matching: query, desiredKeys: desiredKeys, resultsLimit: resultsLimit)
        }

        func records(continuingMatchFrom cursor: QueryCursor, desiredKeys: [String]?, resultsLimit: Int) async throws -> QueryPage {
            try await base.records(continuingMatchFrom: cursor, desiredKeys: desiredKeys, resultsLimit: resultsLimit)
        }

        func modifyRecords(saving: [CKRecord], deleting: [CKRecord.ID]) async throws {
            guard deleting.isEmpty, !saving.isEmpty, saving.allSatisfy({ $0.recordType == "Vector" }) else {
                return try await base.modifyRecords(saving: saving, deleting: deleting)
            }

            // Large seed batches can outlast the normal store's 10-second request timeout.
            let configuration = CKOperation.Configuration()
            configuration.timeoutIntervalForRequest = 60
            configuration.timeoutIntervalForResource = 60
            try await base.configuredWith(configuration: configuration) { database in
                let result = try await database.modifyRecords(saving: saving, deleting: [], savePolicy: .allKeys, atomically: true)
                for saved in result.saveResults.values {
                    _ = try saved.get()
                }
            }
        }

        func saveIfUnchanged(_ records: [CKRecord]) async throws -> [(CKRecord.ID, Result<CKRecord, any Error>)] {
            try await base.saveIfUnchanged(records)
        }

        func fetchRecord(id: CKRecord.ID) async throws -> CKRecord? {
            try await base.fetchRecord(id: id)
        }

        func fetchRecords(ids: [CKRecord.ID]) async throws -> [CKRecord] {
            try await base.fetchRecords(ids: ids)
        }
    }
}
