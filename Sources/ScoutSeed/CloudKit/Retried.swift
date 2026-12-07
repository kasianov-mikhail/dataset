//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import CloudKit

func retried(_ operation: () async throws -> Void) async throws {
    for attempt in 0..<5 {
        do {
            try await operation()
            return
        } catch let error as CKError {
            guard attempt < 4 else {
                throw error
            }
            let children = error.partialErrorsByItemID?.values.compactMap { $0 as? CKError } ?? []
            let errors = children.isEmpty ? [error] : children
            guard errors.allSatisfy({ $0.isTransient }) else {
                throw error
            }
            let seconds = errors.compactMap(\.retryAfterSeconds).max() ?? 30
            try await Task.sleep(for: .seconds(max(seconds, 1)))
        }
    }
}

extension CKError {
    fileprivate var isTransient: Bool {
        switch code {
        case .networkUnavailable, .networkFailure, .serviceUnavailable, .requestRateLimited, .zoneBusy, .accountTemporarilyUnavailable, .operationCancelled:
            true
        default:
            retryAfterSeconds != nil
        }
    }
}
