//
//  BriefingViewModelTests.swift
//  speakids-iOSTests
//
//  Created by Seoyoung Lee on 12/20/26.
//

import Testing

@testable import speakids_iOS

struct BriefingViewModelTests {

    @Test
    func hasCorrectInitialState() {
        let service = MockBriefingService()
        let viewModel = BriefingViewModel(service: service)

        #expect(viewModel.briefing == nil)
        #expect(viewModel.hasFetched == false)
        #expect(viewModel.phase == .compose)
        #expect(viewModel.lastSentKidID == nil)
        #expect(viewModel.generatingKidID == nil)
        #expect(viewModel.refiningBriefingID == nil)
        #expect(viewModel.sentKidIDs.isEmpty)
        #expect(viewModel.instruction.isEmpty)
        #expect(!viewModel.canRefine)
    }

    @Test
    func fetchesDailyBriefingsSuccessfully() async throws {
        let service = MockBriefingService()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()

        let briefing = try #require(viewModel.briefing)

        #expect(viewModel.hasFetched)
        #expect(briefing.kids.count == 2)
        #expect(briefing.kids.map(\.id) == [1, 2])
        #expect(briefing.recordedKidNames == ["김지우", "이하준"])
    }

    @Test
    func createsBriefingWhenMessageIsMissing() async throws {
        let service = MockBriefingService()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()

        let before = try #require(
            viewModel.briefing?.kids.first { $0.id == 2 }
        )

        #expect(before.briefing == nil)

        await viewModel.prepareDailyBriefing(kidID: 2)

        let after = try #require(
            viewModel.briefing?.kids.first { $0.id == 2 }
        )

        #expect(after.briefing != nil)
        #expect(after.briefing?.id == 6)
        #expect(viewModel.generatingKidID == nil)
    }

    @Test
    func marksKidAsSent() async {
        let service = MockBriefingService()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()

        #expect(viewModel.isSent(kidID: 1) == false)

        viewModel.markSent(kidID: 1)

        #expect(viewModel.isSent(kidID: 1))
        #expect(viewModel.sentKidIDs.contains(1))
    }
    
    @Test
    func setsHasFetchedWhenFetchFails() async {
        let service = BriefingServiceSpy()
        service.shouldFailFetch = true

        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()

        #expect(viewModel.briefing == nil)
        #expect(viewModel.hasFetched)
        #expect(service.fetchCallCount == 1)
    }
    
    @Test
    func doesNotCreateExistingBriefing() async {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()
        await viewModel.prepareDailyBriefing(kidID: 1)

        #expect(service.createCallCount == 0)
    }

    @Test
    func doesNotUpdateWithBlankInstruction() async {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()
        await viewModel.updateDailyBriefing(
            briefingID: 5,
            instruction: "   "
        )

        #expect(service.updateCallCount == 0)
    }

    @Test
    func doesNotMarkUnknownKidAsSent() async {
        let service = MockBriefingService()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()
        viewModel.markSent(kidID: 999)

        #expect(viewModel.sentKidIDs.isEmpty)
        #expect(viewModel.isSent(kidID: 999) == false)
    }

    @Test
    func preservesBriefingWhenFetchFails() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()

        let before = try #require(viewModel.briefing)

        service.shouldFailFetch = true
        await viewModel.fetchDailyBriefings()

        let after = try #require(viewModel.briefing)

        #expect(after.date == before.date)
        #expect(after.kids.map(\.id) == before.kids.map(\.id))
        #expect(after.recordedKidNames == before.recordedKidNames)
        #expect(viewModel.hasFetched)
        #expect(service.fetchCallCount == 2)
    }

    @Test
    func handlesBriefingCreationFailure() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()

        service.shouldFailCreate = true
        await viewModel.prepareDailyBriefing(kidID: 2)

        let kid = try #require(
            viewModel.briefing?.kids.first { $0.id == 2 }
        )

        #expect(kid.briefing == nil)
        #expect(viewModel.generatingKidID == nil)
        #expect(service.createCallCount == 1)
    }

    @Test
    func preservesContentWhenUpdateFails() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()

        let before = try #require(
            viewModel.briefing?.kids.first { $0.id == 1 }?.briefing
        )

        service.shouldFailUpdate = true
        await viewModel.updateDailyBriefing(
            briefingID: 5,
            instruction: "더 간결하게"
        )

        let after = try #require(
            viewModel.briefing?.kids.first { $0.id == 1 }?.briefing
        )

        #expect(after.id == before.id)
        #expect(after.content == before.content)
        #expect(viewModel.refiningBriefingID == nil)
        #expect(service.updateCallCount == 1)
    }

    @Test
    func updatesBriefingSuccessfully() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()
        await viewModel.updateDailyBriefing(
            briefingID: 5,
            instruction: "더 간결하게"
        )

        let message = try #require(
            viewModel.briefing?.kids.first { $0.id == 1 }?.briefing
        )

        #expect(message.id == 5)
        #expect(
            message.content == "더 간결하게 요청을 반영해 브리핑을 다듬었어요."
        )
        #expect(viewModel.refiningBriefingID == nil)
        #expect(service.updateCallCount == 1)
    }
    
    @Test
    func preventsDuplicateCreation() async {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()

        service.shouldSuspendCreate = true

        let firstTask = Task {
            defer { service.createGate.finishAttempt() }
            await viewModel.prepareDailyBriefing(kidID: 2)
        }

        guard await service.createGate.waitUntilSuspended() else {
            Issue.record("첫 번째 생성 요청이 중단되지 않았습니다.")
            await firstTask.value
            return
        }

        #expect(viewModel.generatingKidID == 2)

        await viewModel.prepareDailyBriefing(kidID: 2)

        #expect(service.createCallCount == 1)

        service.createGate.resume()
        await firstTask.value

        #expect(viewModel.generatingKidID == nil)
        #expect(
            viewModel.briefing?.kids.first { $0.id == 2 }?.briefing != nil
        )
    }
    
    @Test
    func preventsDuplicateUpdate() async {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()

        service.shouldSuspendUpdate = true

        let firstTask = Task {
            defer { service.updateGate.finishAttempt() }

            await viewModel.updateDailyBriefing(
                briefingID: 5,
                instruction: "더 간결하게"
            )
        }

        guard await service.updateGate.waitUntilSuspended() else {
            Issue.record("첫 번째 수정 요청이 중단되지 않았습니다.")
            await firstTask.value
            return
        }

        #expect(viewModel.refiningBriefingID == 5)

        await viewModel.updateDailyBriefing(
            briefingID: 5,
            instruction: "더 자세하게"
        )

        #expect(service.updateCallCount == 1)

        service.updateGate.resume()
        await firstTask.value

        #expect(viewModel.refiningBriefingID == nil)

        let content = viewModel.briefing?.kids
            .first { $0.id == 1 }?.briefing?.content

        #expect(
            content == "더 간결하게 요청을 반영해 브리핑을 다듬었어요."
        )
    }
    
    @Test
    func preventsUpdateWhileCreating() async {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()

        service.shouldSuspendCreate = true

        let firstTask = Task {
            defer { service.createGate.finishAttempt() }
            await viewModel.prepareDailyBriefing(kidID: 2)
        }

        guard await service.createGate.waitUntilSuspended() else {
            Issue.record("생성 요청이 중단되지 않았습니다.")
            await firstTask.value
            return
        }

        #expect(viewModel.generatingKidID == 2)

        await viewModel.updateDailyBriefing(
            briefingID: 5,
            instruction: "더 간결하게"
        )

        #expect(service.createCallCount == 1)
        #expect(service.updateCallCount == 0)

        service.createGate.resume()
        await firstTask.value

        #expect(viewModel.generatingKidID == nil)
        #expect(viewModel.refiningBriefingID == nil)
    }

    @Test
    func selectsFirstUnsentKidInitially() async {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        await viewModel.fetchDailyBriefings()
        viewModel.markSent(kidID: 1)
        viewModel.selectInitialKid()

        #expect(viewModel.selectedKidID == 2)
        #expect(viewModel.selectedKid?.id == 2)
    }

    @Test
    func selectsRequestedKid() async {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        #expect(viewModel.selectedKidID == 1)

        viewModel.selectKid(kidID: 2)

        #expect(viewModel.selectedKidID == 2)
        #expect(viewModel.selectedKid?.id == 2)
    }

    @Test
    func ignoresUnknownKidSelection() async {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        await viewModel.fetchDailyBriefings()
        viewModel.selectKid(kidID: 1)
        viewModel.selectKid(kidID: 999)

        #expect(viewModel.selectedKidID == 1)
        #expect(viewModel.selectedKid?.id == 1)
    }

    @Test
    func excludesSentKidsFromRemainingKids() async {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        await viewModel.fetchDailyBriefings()
        #expect(viewModel.remainingKids.map(\.id) == [1, 2])

        viewModel.markSent(kidID: 1)

        #expect(viewModel.remainingKids.map(\.id) == [2])
    }

    @Test
    func selectsFirstKidWhenAllKidsAreSent() async {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        await viewModel.fetchDailyBriefings()
        viewModel.markSent(kidID: 1)
        viewModel.markSent(kidID: 2)
        viewModel.selectInitialKid()

        #expect(viewModel.remainingKids.isEmpty)
        #expect(viewModel.selectedKidID == 1)
        #expect(viewModel.selectedKid?.id == 1)
        #expect(viewModel.phase == .allDone)
    }

    @Test
    func leavesSelectionEmptyBeforeFetch() {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        viewModel.selectKid(kidID: 1)
        viewModel.selectInitialKid()

        #expect(viewModel.selectedKidID == nil)
        #expect(viewModel.selectedKid == nil)
        #expect(viewModel.remainingKids.isEmpty)
    }

    @Test
    func transitionsToSentAfterSending() async {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()

        let isCompleted = viewModel.completeSending(kidID: 1)

        #expect(isCompleted)
        #expect(viewModel.phase == .sent)
        #expect(viewModel.lastSentKidID == 1)
        #expect(viewModel.lastSentKid?.id == 1)
        #expect(viewModel.remainingKids.map(\.id) == [2])
    }

    @Test
    func transitionsToAllDoneAfterLastKid() async {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        #expect(viewModel.completeSending(kidID: 1))
        viewModel.continueBriefing()
        await viewModel.prepareDailyBriefing(kidID: 2)

        let isCompleted = viewModel.completeSending(kidID: 2)

        #expect(isCompleted)
        #expect(viewModel.phase == .allDone)
        #expect(viewModel.lastSentKidID == 2)
        #expect(viewModel.remainingKids.isEmpty)

        viewModel.continueBriefing()
        #expect(viewModel.phase == .allDone)
    }

    @Test
    func selectsNextKidWhenContinuing() async {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        #expect(viewModel.completeSending(kidID: 1))

        viewModel.continueBriefing()

        #expect(viewModel.phase == .compose)
        #expect(viewModel.selectedKidID == 2)
        #expect(viewModel.selectedKid?.id == 2)
    }

    @Test
    func doesNotCompleteWhenKidsAreEmpty() async throws {
        let service = BriefingServiceSpy()
        service.fetchResponse = BriefingModel(
            date: "2026-12-20",
            recordedKidNames: [],
            kids: []
        )
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()

        let briefing = try #require(viewModel.briefing)
        #expect(briefing.kids.isEmpty)
        #expect(viewModel.phase == .compose)
        #expect(viewModel.selectedKidID == nil)
    }

    @Test
    func ignoresDuplicateSendCompletion() async {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        #expect(viewModel.completeSending(kidID: 1))
        viewModel.continueBriefing()

        let isCompleted = viewModel.completeSending(kidID: 1)

        #expect(!isCompleted)
        #expect(viewModel.phase == .compose)
        #expect(viewModel.lastSentKidID == 1)
        #expect(viewModel.selectedKidID == 2)
        #expect(viewModel.remainingKids.map(\.id) == [2])
    }

    @Test
    func ignoresUnknownSendCompletion() async {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()

        let isCompleted = viewModel.completeSending(kidID: 999)

        #expect(!isCompleted)
        #expect(viewModel.phase == .compose)
        #expect(viewModel.lastSentKidID == nil)
        #expect(viewModel.sentKidIDs.isEmpty)
        #expect(viewModel.remainingKids.map(\.id) == [1, 2])
    }

    @Test
    func enablesRefinementOnlyWithMessageAndNonblankInstruction() async {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        viewModel.instruction = "더 간결하게"
        #expect(!viewModel.canRefine)

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        viewModel.instruction = "  \n  "
        #expect(!viewModel.canRefine)
        await viewModel.refineSelectedBriefing()
        #expect(service.updateCallCount == 0)

        viewModel.instruction = "더 간결하게"
        #expect(viewModel.canRefine)

        viewModel.selectKid(kidID: 2)
        viewModel.instruction = "더 자세하게"
        #expect(!viewModel.canRefine)
        await viewModel.refineSelectedBriefing()
        #expect(service.updateCallCount == 0)
    }

    @Test
    func clearsInstructionAfterSuccessfulRefinement() async {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        viewModel.instruction = "더 간결하게"

        await viewModel.refineSelectedBriefing()

        #expect(viewModel.instruction.isEmpty)
        #expect(!viewModel.canRefine)
        #expect(service.updateCallCount == 1)
        #expect(
            viewModel.selectedKid?.briefing?.content == "더 간결하게 요청을 반영해 브리핑을 다듬었어요."
        )
    }

    @Test
    func clearsInstructionWhenSuccessfulResponseHasSameContent() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        let message = try #require(viewModel.selectedKid?.briefing)
        service.updateResponse = message
        viewModel.instruction = "기존 내용 유지"

        await viewModel.refineSelectedBriefing()

        #expect(viewModel.instruction.isEmpty)
        #expect(viewModel.selectedKid?.briefing?.content == message.content)
        #expect(service.updateCallCount == 1)
    }

    @Test
    func preservesInstructionWhenRefinementFails() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        let message = try #require(viewModel.selectedKid?.briefing)
        service.shouldFailUpdate = true
        viewModel.instruction = "더 간결하게"

        await viewModel.refineSelectedBriefing()

        #expect(viewModel.instruction == "더 간결하게")
        #expect(viewModel.canRefine)
        #expect(viewModel.selectedKid?.briefing?.content == message.content)
        #expect(service.updateCallCount == 1)
    }

    @Test
    func clearsInstructionOnlyWhenSelectionChanges() async {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        viewModel.instruction = "더 간결하게"

        viewModel.selectKid(kidID: 1)
        viewModel.selectKid(kidID: 999)
        #expect(viewModel.instruction == "더 간결하게")

        viewModel.selectKid(kidID: 2)
        #expect(viewModel.instruction.isEmpty)
    }

    @Test
    func clearsInstructionWhenContinuingBriefing() async {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        viewModel.instruction = "더 간결하게"
        #expect(viewModel.completeSending(kidID: 1))

        viewModel.continueBriefing()

        #expect(viewModel.selectedKidID == 2)
        #expect(viewModel.instruction.isEmpty)
    }

    @Test
    func preservesNewInstructionWhileRefinementIsInFlight() async {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        viewModel.instruction = "더 간결하게"
        service.shouldSuspendUpdate = true

        let firstTask = Task {
            defer { service.updateGate.finishAttempt() }
            await viewModel.refineSelectedBriefing()
        }

        guard await service.updateGate.waitUntilSuspended() else {
            Issue.record("수정 요청이 중단되지 않았습니다.")
            await firstTask.value
            return
        }

        #expect(!viewModel.canRefine)
        viewModel.instruction = "더 자세하게"
        await viewModel.refineSelectedBriefing()
        #expect(service.updateCallCount == 1)

        service.updateGate.resume()
        await firstTask.value

        #expect(viewModel.instruction == "더 자세하게")
        #expect(viewModel.canRefine)
    }

    @Test
    func preservesNextKidsInstructionWhileRefinementIsInFlight() async {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()
        await viewModel.prepareDailyBriefing(kidID: 2)
        viewModel.selectInitialKid()
        viewModel.instruction = "더 간결하게"
        service.shouldSuspendUpdate = true

        let firstTask = Task {
            defer { service.updateGate.finishAttempt() }
            await viewModel.refineSelectedBriefing()
        }

        guard await service.updateGate.waitUntilSuspended() else {
            Issue.record("수정 요청이 중단되지 않았습니다.")
            await firstTask.value
            return
        }

        viewModel.selectKid(kidID: 2)
        viewModel.instruction = "더 간결하게"
        #expect(!viewModel.canRefine)

        service.updateGate.resume()
        await firstTask.value

        #expect(viewModel.selectedKidID == 2)
        #expect(viewModel.instruction == "더 간결하게")
        #expect(viewModel.canRefine)
        #expect(viewModel.selectedKid?.briefing?.id == 6)
    }

    @Test
    func ignoresRefinementResponseForDifferentBriefing() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()
        await viewModel.prepareDailyBriefing(kidID: 2)
        viewModel.selectInitialKid()
        let originalMessage = try #require(viewModel.selectedKid?.briefing)
        let otherMessage = try #require(
            viewModel.briefing?.kids.first { $0.id == 2 }?.briefing
        )
        service.updateResponse = BriefingMessageModel(id: otherMessage.id, content: "잘못된 응답")
        viewModel.instruction = "더 간결하게"

        await viewModel.refineSelectedBriefing()

        #expect(viewModel.instruction == "더 간결하게")
        #expect(viewModel.selectedKid?.briefing?.content == originalMessage.content)
        #expect(
            viewModel.briefing?.kids.first { $0.id == 2 }?.briefing?.content == otherMessage.content
        )
    }

}

private final class BriefingServiceSpy {
    var shouldFailFetch = false
    var fetchResponse: BriefingModel?
    var shouldFailCreate = false
    var shouldFailUpdate = false
    var updateResponse: BriefingMessageModel?
    var shouldSuspendCreate = false
    var shouldSuspendUpdate = false

    var fetchCallCount = 0
    var createCallCount = 0
    var updateCallCount = 0

    let createGate = BriefingRequestGate()
    let updateGate = BriefingRequestGate()
    
    private let mockService = MockBriefingService()
}

extension BriefingServiceSpy: BriefingServiceProtocol {
    var isMock: Bool {
        true
    }

    func fetchDailyBriefings() async throws -> BriefingModel {
        fetchCallCount += 1

        if shouldFailFetch {
            throw MockBriefingError.requestFailed
        }

        if let fetchResponse { return fetchResponse }
        return try await mockService.fetchDailyBriefings()
    }

    func createDailyBriefing(
        kidID: Int,
        date: String
    ) async throws -> BriefingMessageModel {
        createCallCount += 1

        if shouldFailCreate {
            throw MockBriefingError.requestFailed
        }

        if shouldSuspendCreate && createCallCount == 1 {
            await createGate.suspend()
        }

        return try await mockService.createDailyBriefing(
            kidID: kidID,
            date: date
        )
    }

    func updateDailyBriefing(
        briefingID: Int,
        instruction: String
    ) async throws -> BriefingMessageModel {
        updateCallCount += 1

        if shouldFailUpdate {
            throw MockBriefingError.requestFailed
        }

        if shouldSuspendUpdate && updateCallCount == 1 {
            await updateGate.suspend()
        }

        if let updateResponse { return updateResponse }
        return try await mockService.updateDailyBriefing(
            briefingID: briefingID,
            instruction: instruction
        )
    }
}

private final class BriefingRequestGate {
    private var continuation: CheckedContinuation<Void, Never>?
    private var startedContinuation: CheckedContinuation<Bool, Never>?
    private var hasFinishedAttempt = false

    func suspend() async {
        await withCheckedContinuation { continuation in
            self.continuation = continuation

            let started = startedContinuation
            startedContinuation = nil
            started?.resume(returning: true)
        }
    }

    func waitUntilSuspended() async -> Bool {
        if continuation != nil {
            return true
        }

        if hasFinishedAttempt {
            return false
        }

        return await withCheckedContinuation { continuation in
            startedContinuation = continuation
        }
    }

    func resume() {
        let pending = continuation
        continuation = nil
        pending?.resume()
    }

    func finishAttempt() {
        hasFinishedAttempt = true

        let started = startedContinuation
        startedContinuation = nil
        started?.resume(returning: false)
    }
}

private enum MockBriefingError: Error {
    case requestFailed
}
