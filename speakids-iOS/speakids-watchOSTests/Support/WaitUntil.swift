//
//  WaitUntil.swift
//  speakids-watchOSTests
//
//  Created by h2e on 1/2/27.
//

func waitUntil(_ condition: () -> Bool) async {
    for _ in 0..<WaitLimit.pollCount where !condition() {
        try? await Task.sleep(for: WaitLimit.pollInterval)
    }
}

private enum WaitLimit {
    static let pollCount = 200
    static let pollInterval: Duration = .milliseconds(10)
}
