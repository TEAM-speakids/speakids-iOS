//
//  VoiceInputViewModelTests.swift
//  speakids-iOSTests
//
//  Created by h2e on 12/28/26.
//

import Testing

@testable import speakids_iOS

struct VoiceInputViewModelTests {
    private let jiwoo = ChildModel(id: 1, name: "김지우")
    private let voiceService = FakeVoiceInputService()
    private let careRecordService = SpyCareRecordService()

    @Test
    func doesNotStartRecognitionWhenAuthorizationIsDenied() async {
        let voiceService = FakeVoiceInputService(isAuthorized: false)
        let viewModel = makeViewModel(voiceService: voiceService)

        await viewModel.startRecording()

        #expect(voiceService.contextualStrings == nil)
    }

    @Test
    func savesNothingWhenRecognitionFailsToStart() async {
        let voiceService = FakeVoiceInputService(canStart: false)
        let viewModel = makeViewModel(voiceService: voiceService)

        await viewModel.startRecording()
        let isSaved = await viewModel.completeRecording()

        #expect(!isSaved)
        #expect(careRecordService.drafts.isEmpty)
    }

    @Test
    func passesRecognitionHintsOfFetchedChildren() async {
        let viewModel = makeViewModel(voiceService: voiceService)

        await viewModel.fetchChildren()
        await viewModel.startRecording()

        #expect(voiceService.contextualStrings == ["김지우", "지우"])
    }

    @Test
    func savesRecordFromLatestTranscript() async throws {
        let viewModel = makeViewModel(voiceService: voiceService)

        await viewModel.startRecording()
        voiceService.sendTranscript("지우가")
        voiceService.sendTranscript("지우가 밥을 먹었어요")
        let isSaved = await viewModel.completeRecording()
        let draft = try #require(careRecordService.drafts.first)

        #expect(isSaved)
        #expect(careRecordService.drafts.count == 1)
        #expect(draft.childID == 1)
        #expect(draft.text == "지우가 밥을 먹었어요")
    }

    @Test
    func stopsRecognitionWhenRecordingCompletes() async {
        let viewModel = makeViewModel(voiceService: voiceService)

        await viewModel.startRecording()
        _ = await viewModel.completeRecording()

        #expect(voiceService.isStopped)
    }

    @Test(arguments: ["", "  \n"])
    func savesNothingWhenTranscriptIsBlank(transcript: String) async {
        let viewModel = makeViewModel(voiceService: voiceService)

        await viewModel.startRecording()
        voiceService.sendTranscript(transcript)
        let isSaved = await viewModel.completeRecording()

        #expect(!isSaved)
        #expect(careRecordService.drafts.isEmpty)
    }

    @Test
    func savesNothingWhenNoChildIsMentioned() async {
        let viewModel = makeViewModel(voiceService: voiceService)

        await viewModel.startRecording()
        voiceService.sendTranscript("오늘 날씨 좋아요")
        let isSaved = await viewModel.completeRecording()

        #expect(!isSaved)
        #expect(careRecordService.drafts.isEmpty)
    }

    @Test
    func reportsFailureWhenSavingFails() async {
        let careRecordService = SpyCareRecordService(failingChildIDs: [jiwoo.id])
        let viewModel = VoiceInputViewModel(
            service: voiceService,
            careRecordService: careRecordService,
            childService: StubChildService(children: [jiwoo])
        )

        await viewModel.startRecording()
        voiceService.sendTranscript("지우가 밥을 먹었어요")
        let isSaved = await viewModel.completeRecording()

        #expect(!isSaved)
        #expect(careRecordService.drafts.count == 1)
    }

    @Test
    func clearsTranscriptWhenRecordingStartsAgain() async {
        let viewModel = makeViewModel(voiceService: voiceService)

        await viewModel.startRecording()
        voiceService.sendTranscript("지우가 밥을 먹었어요")
        _ = await viewModel.completeRecording()
        await viewModel.startRecording()
        let isSaved = await viewModel.completeRecording()

        #expect(!isSaved)
        #expect(careRecordService.drafts.count == 1)
    }

    @Test
    func resetsAudioLevelWhenRecognitionStops() async {
        let viewModel = makeViewModel(voiceService: voiceService)

        await viewModel.startRecording()
        voiceService.sendAudioLevel(0.8)
        await waitUntil { viewModel.audioLevel == 0.8 }
        #expect(viewModel.audioLevel == 0.8)

        viewModel.cancelRecording()
        await waitUntil { viewModel.audioLevel == 0 }
        #expect(viewModel.audioLevel == 0)
    }

    private func makeViewModel(voiceService: FakeVoiceInputService) -> VoiceInputViewModel {
        VoiceInputViewModel(
            service: voiceService,
            careRecordService: careRecordService,
            childService: StubChildService(children: [jiwoo])
        )
    }
}

private final class FakeVoiceInputService {
    private(set) var contextualStrings: [String]?
    private(set) var isStopped = false

    private var transcriptContinuation: AsyncStream<String>.Continuation?
    private var audioLevelContinuation: AsyncStream<Float>.Continuation?

    private let isAuthorized: Bool
    private let canStart: Bool

    init(isAuthorized: Bool = true, canStart: Bool = true) {
        self.isAuthorized = isAuthorized
        self.canStart = canStart
    }

    func sendTranscript(_ transcript: String) {
        transcriptContinuation?.yield(transcript)
    }

    func sendAudioLevel(_ audioLevel: Float) {
        audioLevelContinuation?.yield(audioLevel)
    }
}

extension FakeVoiceInputService: VoiceInputRecognitionServiceProtocol {
    func requestAuthorization() async -> Bool {
        isAuthorized
    }

    func startRecognition(contextualStrings: [String]) throws -> VoiceInputModel {
        guard canStart else { throw TestError.failed }

        self.contextualStrings = contextualStrings
        isStopped = false
        let (transcripts, transcriptContinuation) = AsyncStream.makeStream(of: String.self)
        let (audioLevels, audioLevelContinuation) = AsyncStream.makeStream(of: Float.self)
        self.transcriptContinuation = transcriptContinuation
        self.audioLevelContinuation = audioLevelContinuation
        return VoiceInputModel(transcripts: transcripts, audioLevels: audioLevels)
    }

    func stopRecognition() {
        isStopped = true
        transcriptContinuation?.finish()
        audioLevelContinuation?.finish()
        transcriptContinuation = nil
        audioLevelContinuation = nil
    }
}
