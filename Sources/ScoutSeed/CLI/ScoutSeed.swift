//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import CloudKit
import Darwin
import Foundation

@main
struct ScoutSeed {
    static func main() async {
        do {
            try await run(Array(CommandLine.arguments.dropFirst()))
        } catch {
            FileHandle.standardError.write(Data("scout-seed: \(error.localizedDescription)\n".utf8))
            exit(EXIT_FAILURE)
        }
    }

    private static func run(_ arguments: [String]) async throws {
        if arguments.first == "build" {
            try build(arguments.dropFirst())
            return
        }

        if arguments == ["--dry-run"] {
            var checkpoint = Checkpoint(owner: UUID(), end: Date().startOfHour)
            try await checkpoint.seed(output: nil, pilotOnly: false)
            return
        }

        let pilotOnly = arguments.first == "--pilot"
        let options = pilotOnly ? Array(arguments.dropFirst()) : arguments

        guard options.count == 2, options[0] == "--container" else {
            throw SeedError.invalidArguments
        }

        let container = CKContainer(identifier: options[1])
        try await container.importSeed(pilotOnly: pilotOnly)
    }
}

extension Calendar {
    static var utc: Self {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }
}
