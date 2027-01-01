//
//  WaitUntil.swift
//  speakids-iOSTests
//
//  Created by h2e on 12/28/26.
//

func waitUntil(_ condition: () -> Bool) async {
    for _ in 0..<WaitLimit.yieldCount where !condition() {
        await Task.yield()
    }
}

private enum WaitLimit {
    static let yieldCount = 1_000
}
