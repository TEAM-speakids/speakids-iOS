//
//  FakeVoiceRecorderService.swift
//  speakids-watchOSTests
//
//  Created by h2e on 1/2/27.
//

import Foundation

@testable import speakids_watchOS

final class FakeVoiceRecorderService {
    var currentLevel: Double = 0
    var currentTime: TimeInterval = 0
    private(set) var isPaused = false
    private(set) var isStopped = false

    private let isPermitted: Bool
    private let canStart: Bool
    private let recordingURL: URL?

    init(
        isPermitted: Bool = true,
        canStart: Bool = true,
        recordingURL: URL? = URL(filePath: "/recording.m4a")
    ) {
        self.isPermitted = isPermitted
        self.canStart = canStart
        self.recordingURL = recordingURL
    }
}

extension FakeVoiceRecorderService: VoiceRecorderServiceProtocol {
    func requestPermission() async -> Bool {
        isPermitted
    }

    func startRecording() throws {
        guard canStart else { throw VoiceRecorderError.recordingFailed }
    }

    func pauseRecording() {
        isPaused = true
    }

    func resumeRecording() {
        isPaused = false
    }

    func stopRecording() -> URL? {
        isStopped = true
        return recordingURL
    }
}
