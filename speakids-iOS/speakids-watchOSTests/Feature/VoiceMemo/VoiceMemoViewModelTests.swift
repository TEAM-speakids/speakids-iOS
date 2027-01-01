//
//  VoiceMemoViewModelTests.swift
//  speakids-watchOSTests
//
//  Created by h2e on 1/2/27.
//

import Foundation
import Testing

@testable import speakids_watchOS

struct VoiceMemoViewModelTests {
    private let recorderService = FakeVoiceRecorderService()
    private let phoneSyncService = StubPhoneSyncService()

    @Test
    func startsInReadyPhase() {
        let viewModel = makeViewModel()

        #expect(viewModel.phase == .ready)
        #expect(viewModel.elapsedText == "00:00")
    }

    @Test
    func staysReadyWhenPermissionIsDenied() async {
        let viewModel = makeViewModel(
            recorderService: FakeVoiceRecorderService(isPermitted: false)
        )

        await viewModel.startRecording()

        #expect(viewModel.phase == .ready)
    }

    @Test
    func staysReadyWhenRecordingFailsToStart() async {
        let viewModel = makeViewModel(
            recorderService: FakeVoiceRecorderService(canStart: false)
        )

        await viewModel.startRecording()

        #expect(viewModel.phase == .ready)
    }

    @Test
    func recordsWhenRecordingStarts() async {
        let viewModel = makeViewModel()

        await viewModel.startRecording()
        let phase = viewModel.phase
        await viewModel.finishRecording()

        #expect(phase == .recording)
    }

    @Test
    func pausesAndResumesRecording() async {
        let viewModel = makeViewModel()

        await viewModel.startRecording()
        viewModel.togglePause()
        let pausedPhase = viewModel.phase
        let isPaused = recorderService.isPaused
        viewModel.togglePause()
        let resumedPhase = viewModel.phase
        let isResumed = !recorderService.isPaused
        await viewModel.finishRecording()

        #expect(pausedPhase == .paused)
        #expect(isPaused)
        #expect(resumedPhase == .recording)
        #expect(isResumed)
    }

    @Test
    func ignoresPauseBeforeRecording() {
        let viewModel = makeViewModel()

        viewModel.togglePause()

        #expect(viewModel.phase == .ready)
        #expect(!recorderService.isPaused)
    }

    @Test
    func ignoresPauseAfterSending() async {
        let viewModel = makeViewModel()

        await viewModel.startRecording()
        await viewModel.finishRecording()
        viewModel.togglePause()

        #expect(viewModel.phase == .sent)
        #expect(!recorderService.isPaused)
    }

    @Test
    func updatesElapsedTimeAndLevelsWhileRecording() async {
        let viewModel = makeViewModel()
        recorderService.currentLevel = 0.5
        recorderService.currentTime = 65

        await viewModel.startRecording()
        await waitUntil { viewModel.elapsedSeconds == 65 }
        let elapsedText = viewModel.elapsedText
        let lastLevel = viewModel.levels.last
        await viewModel.finishRecording()

        #expect(elapsedText == "01:05")
        #expect(lastLevel == 0.5)
    }

    @Test
    func sendsRecordingWhenRecordingFinishes() async throws {
        let viewModel = makeViewModel()

        await viewModel.startRecording()
        await viewModel.finishRecording()
        let sentURL = try #require(phoneSyncService.sentURLs.first)

        #expect(viewModel.phase == .sent)
        #expect(recorderService.isStopped)
        #expect(phoneSyncService.sentURLs.count == 1)
        #expect(sentURL.lastPathComponent == "recording.m4a")
    }

    @Test
    func resetsWhenRecordingHasNoFile() async {
        let viewModel = makeViewModel(
            recorderService: FakeVoiceRecorderService(recordingURL: nil)
        )

        await viewModel.startRecording()
        await viewModel.finishRecording()

        #expect(viewModel.phase == .ready)
        #expect(phoneSyncService.sentURLs.isEmpty)
    }

    @Test
    func resetsWhenSendingFails() async {
        let phoneSyncService = StubPhoneSyncService(isSuccess: false)
        let viewModel = VoiceMemoViewModel(
            recorderService: recorderService,
            phoneSyncService: phoneSyncService
        )

        await viewModel.startRecording()
        await viewModel.finishRecording()

        #expect(viewModel.phase == .ready)
        #expect(phoneSyncService.sentURLs.count == 1)
    }

    @Test
    func clearsElapsedTimeAndLevelsWhenReset() async {
        let viewModel = makeViewModel()
        recorderService.currentLevel = 0.5
        recorderService.currentTime = 65

        await viewModel.startRecording()
        await waitUntil { viewModel.elapsedSeconds == 65 }
        await viewModel.finishRecording()
        viewModel.resetMemo()

        #expect(viewModel.phase == .ready)
        #expect(viewModel.elapsedSeconds == 0)
        #expect(viewModel.levels.allSatisfy { $0 == 0 })
    }

    private func makeViewModel() -> VoiceMemoViewModel {
        makeViewModel(recorderService: recorderService)
    }

    private func makeViewModel(
        recorderService: FakeVoiceRecorderService
    ) -> VoiceMemoViewModel {
        VoiceMemoViewModel(
            recorderService: recorderService,
            phoneSyncService: phoneSyncService
        )
    }
}
