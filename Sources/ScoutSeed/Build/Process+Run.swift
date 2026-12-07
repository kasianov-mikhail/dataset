//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

extension Process {
    @discardableResult
    func runAndWait(capture: Bool = false) throws -> Data {
        let output = Pipe()
        if capture {
            standardOutput = output
        }

        try run()
        let data = capture ? output.fileHandleForReading.readDataToEndOfFile() : Data()
        waitUntilExit()

        guard terminationReason == .exit, terminationStatus == 0 else {
            throw BuildError(message: "\(executableURL?.lastPathComponent ?? "Process") failed with status \(terminationStatus).")
        }

        return data
    }
}
