//
//  StubPhoneSyncService.swift
//  speakids-watchOSTests
//
//  Created by h2e on 1/2/27.
//

import Foundation

@testable import speakids_watchOS

final class StubPhoneSyncService {
    private(set) var sentURLs: [URL] = []

    private let isSuccess: Bool

    init(isSuccess: Bool = true) {
        self.isSuccess = isSuccess
    }
}

extension StubPhoneSyncService: PhoneSyncServiceProtocol {
    func sendRecording(at url: URL) async -> Bool {
        sentURLs.append(url)
        return isSuccess
    }
}
