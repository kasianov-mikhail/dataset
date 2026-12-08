//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

// Bump when control or vector batch ordering changes. See SeedBatchOrderTests.
let profileVersion = 2

extension URL {
    var checkpoint: Checkpoint {
        get throws {
            var checkpoint: Checkpoint

            if FileManager.default.fileExists(atPath: path) {
                checkpoint = try JSONDecoder().decode(Checkpoint.self, from: Data(contentsOf: self))
            } else {
                checkpoint = Checkpoint(owner: UUID(), end: Date().startOfHour)
            }

            guard checkpoint.next == 0 || checkpoint.profileVersion == profileVersion else {
                throw SeedError.incompatibleCheckpoint
            }

            checkpoint.profileVersion = profileVersion
            try checkpoint.save(to: self)
            return checkpoint
        }
    }
}

extension Date {
    var startOfHour: Date {
        Calendar.utc.dateInterval(of: .hour, for: self)!.start
    }
}
