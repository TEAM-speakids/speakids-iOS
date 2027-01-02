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

    @Test
    func olderFetchDoesNotFinishLoadingBeforeLatestFetch() async {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)
        service.suspendedFetchCalls = [1, 2]

        let firstTask = Task {
            defer { service.fetchGate.finishAttempt() }
            return await viewModel.fetchDailyBriefings()
        }
        guard await service.fetchGate.waitUntilSuspended() else {
            Issue.record("첫 조회 요청이 중단되지 않았습니다.")
            _ = await firstTask.value
            return
        }

        let secondTask = Task {
            defer { service.secondFetchGate.finishAttempt() }
            return await viewModel.fetchDailyBriefings()
        }
        guard await service.secondFetchGate.waitUntilSuspended() else {
            service.fetchGate.resume()
            _ = await firstTask.value
            _ = await secondTask.value
            Issue.record("두 번째 조회 요청이 중단되지 않았습니다.")
            return
        }

        service.fetchGate.resume()
        let isFirstApplied = await firstTask.value
        #expect(!isFirstApplied)
        #expect(!viewModel.hasFetched)
        #expect(viewModel.briefing == nil)

        service.secondFetchGate.resume()
        let isSecondApplied = await secondTask.value
        #expect(isSecondApplied)
        #expect(viewModel.hasFetched)
        #expect(viewModel.briefing != nil)
    }

    @Test
    func ignoresOlderFetchWhenLatestFetchFinishesFirst() async {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)
        service.suspendedFetchCalls = [1]
        service.fetchResponsesByCall[1] = BriefingModel(
            date: "2026-12-20",
            recordedKidNames: [],
            kids: []
        )
        service.fetchResponsesByCall[2] = BriefingModel(
            date: "2026-12-21",
            recordedKidNames: [],
            kids: []
        )

        let firstTask = Task {
            defer { service.fetchGate.finishAttempt() }
            return await viewModel.fetchDailyBriefings()
        }
        guard await service.fetchGate.waitUntilSuspended() else {
            Issue.record("첫 조회 요청이 중단되지 않았습니다.")
            _ = await firstTask.value
            return
        }

        let isSecondApplied = await viewModel.fetchDailyBriefings()
        #expect(isSecondApplied)
        service.fetchGate.resume()
        let isFirstApplied = await firstTask.value

        #expect(!isFirstApplied)
        #expect(viewModel.briefing?.date == "2026-12-21")
    }

    @Test
    func cancelledFetchDoesNotApplyResponse() async {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)
        service.suspendedFetchCalls = [1]

        let task = Task {
            defer { service.fetchGate.finishAttempt() }
            return await viewModel.fetchDailyBriefings()
        }
        guard await service.fetchGate.waitUntilSuspended() else {
            Issue.record("조회 요청이 중단되지 않았습니다.")
            _ = await task.value
            return
        }

        task.cancel()
        service.fetchGate.resume()
        let isApplied = await task.value

        #expect(!isApplied)
        #expect(viewModel.briefing == nil)
        #expect(!viewModel.hasFetched)
    }

    @Test
    func preservesUpdatedContentWhenEarlierFetchReturns() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()
        service.fetchResponsesByCall[2] = try #require(viewModel.briefing)
        service.suspendedFetchCalls = [2]

        let fetchTask = Task {
            defer { service.secondFetchGate.finishAttempt() }
            return await viewModel.fetchDailyBriefings()
        }
        guard await service.secondFetchGate.waitUntilSuspended() else {
            Issue.record("조회 요청이 중단되지 않았습니다.")
            _ = await fetchTask.value
            return
        }

        let isUpdated = await viewModel.updateDailyBriefing(
            briefingID: 5,
            instruction: "더 간결하게"
        )
        #expect(isUpdated)
        service.secondFetchGate.resume()
        let isApplied = await fetchTask.value

        #expect(!isApplied)
        #expect(
            viewModel.briefing?.kids.first { $0.id == 1 }?.briefing?.content
                == "더 간결하게 요청을 반영해 브리핑을 다듬었어요."
        )
    }

    @Test
    func preparesSelectedKidAfterPreviousCreationCompletes() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)
        var response = try await MockBriefingService().fetchDailyBriefings()
        response.kids[0].briefing = nil
        service.fetchResponse = response
        service.shouldSuspendCreate = true

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        let firstTask = Task {
            defer { service.createGate.finishAttempt() }
            await viewModel.prepareSelectedDailyBriefing()
        }
        guard await service.createGate.waitUntilSuspended() else {
            Issue.record("생성 요청이 중단되지 않았습니다.")
            await firstTask.value
            return
        }

        firstTask.cancel()
        viewModel.selectKid(kidID: 2)
        let secondTask = Task { await viewModel.prepareSelectedDailyBriefing() }
        await Task.yield()
        #expect(service.createCallCount == 1)

        service.createGate.resume()
        await firstTask.value
        await secondTask.value

        #expect(service.createCallCount == 2)
        #expect(viewModel.briefing?.kids.first { $0.id == 1 }?.briefing?.id == 5)
        #expect(viewModel.selectedKid?.briefing?.id == 6)
        #expect(viewModel.generatingKidID == nil)
    }

    @Test
    func reusesInFlightCreationAfterBriefingReentry() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)
        var response = try await MockBriefingService().fetchDailyBriefings()
        response.kids[0].briefing = nil
        service.fetchResponsesByCall[1] = response
        service.shouldSuspendCreate = true

        await viewModel.fetchAndSelectInitialKid()
        let firstPreparation = Task {
            defer { service.createGate.finishAttempt() }
            await viewModel.prepareSelectedDailyBriefing()
        }
        guard await service.createGate.waitUntilSuspended() else {
            Issue.record("생성 요청이 중단되지 않았습니다.")
            await firstPreparation.value
            return
        }

        firstPreparation.cancel()
        let (reentryStarts, reentryStart) = AsyncStream<Void>.makeStream()
        var hasFinishedReentry = false
        let secondPreparation = Task {
            reentryStart.yield(())
            reentryStart.finish()
            await viewModel.fetchAndSelectInitialKid()
            await viewModel.prepareSelectedDailyBriefing()
            hasFinishedReentry = true
        }

        var starts = reentryStarts.makeAsyncIterator()
        _ = await starts.next()
        #expect(!hasFinishedReentry)
        #expect(service.fetchCallCount == 1)
        #expect(service.createCallCount == 1)

        service.createGate.resume()
        await firstPreparation.value
        await secondPreparation.value

        #expect(hasFinishedReentry)
        #expect(service.fetchCallCount == 2)
        #expect(service.createCallCount == 1)
        #expect(viewModel.selectedKid?.briefing?.id == 5)
        #expect(viewModel.generatingKidID == nil)
    }

    @Test
    func blocksSendingUntilReentryFetchAppliesCurrentContact() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)
        await viewModel.fetchAndSelectInitialKid()
        let originalTarget = try #require(viewModel.sendTarget)
        let originalDraft = try #require(viewModel.messageDraft(for: originalTarget))
        let kid = try #require(viewModel.selectedKid)
        var updatedBriefing = try #require(viewModel.briefing)
        let updatedPhone = "010-9876-5432"
        updatedBriefing.kids[0] = BriefingKidModel(
            id: kid.id,
            name: kid.name,
            age: kid.age,
            recordCount: kid.recordCount,
            summary: kid.summary,
            parent: BriefingParentModel(name: "김OO", phone: updatedPhone),
            briefing: kid.briefing
        )

        service.shouldFailFetch = true
        await viewModel.fetchAndSelectInitialKid()

        #expect(viewModel.selectedKid?.parent?.phone == originalDraft.recipient)
        #expect(viewModel.sendTarget == nil)
        #expect(viewModel.messageDraft(for: originalTarget) == nil)

        service.shouldFailFetch = false
        service.fetchResponsesByCall[3] = updatedBriefing
        service.suspendedFetchCalls = [3]
        let refresh = Task {
            defer { service.secondFetchGate.finishAttempt() }
            await viewModel.fetchAndSelectInitialKid()
        }
        guard await service.secondFetchGate.waitUntilSuspended() else {
            Issue.record("재조회 요청이 중단되지 않았습니다.")
            await refresh.value
            return
        }

        #expect(viewModel.sendTarget == nil)
        #expect(viewModel.messageDraft(for: originalTarget) == nil)

        service.secondFetchGate.resume()
        await refresh.value

        let currentTarget = try #require(viewModel.sendTarget)
        let currentDraft = try #require(viewModel.messageDraft(for: currentTarget))
        #expect(currentDraft.recipient == updatedPhone)
    }

    @Test
    func preparesSelectedKidAfterRefinementCompletes() async {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)
        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        viewModel.instruction = "더 간결하게"
        service.shouldSuspendUpdate = true

        let updateTask = Task {
            defer { service.updateGate.finishAttempt() }
            await viewModel.refineSelectedBriefing()
        }
        guard await service.updateGate.waitUntilSuspended() else {
            Issue.record("수정 요청이 중단되지 않았습니다.")
            await updateTask.value
            return
        }

        viewModel.selectKid(kidID: 2)
        let preparationTask = Task { await viewModel.prepareSelectedDailyBriefing() }
        await Task.yield()
        #expect(service.createCallCount == 0)

        service.updateGate.resume()
        await updateTask.value
        await preparationTask.value

        #expect(service.createCallCount == 1)
        #expect(viewModel.selectedKid?.briefing?.id == 6)
        #expect(viewModel.refiningBriefingID == nil)
    }

    @Test
    func cancelledPreparationDoesNotCreateAfterRefinementCompletes() async {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)
        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        viewModel.instruction = "더 간결하게"
        service.shouldSuspendUpdate = true

        let updateTask = Task {
            defer { service.updateGate.finishAttempt() }
            await viewModel.refineSelectedBriefing()
        }
        guard await service.updateGate.waitUntilSuspended() else {
            Issue.record("수정 요청이 중단되지 않았습니다.")
            await updateTask.value
            return
        }

        viewModel.selectKid(kidID: 2)
        let preparationTask = Task { await viewModel.prepareSelectedDailyBriefing() }
        await Task.yield()
        preparationTask.cancel()
        viewModel.selectKid(kidID: 1)

        service.updateGate.resume()
        await updateTask.value
        await preparationTask.value

        #expect(service.createCallCount == 0)
        #expect(viewModel.selectedKidID == 1)
    }

    @Test
    func ignoresUpdateForPreviousDate() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)
        await viewModel.fetchDailyBriefings()
        let original = try #require(viewModel.briefing)
        service.shouldSuspendUpdate = true

        let updateTask = Task {
            defer { service.updateGate.finishAttempt() }
            return await viewModel.updateDailyBriefing(briefingID: 5, instruction: "더 간결하게")
        }
        guard await service.updateGate.waitUntilSuspended() else {
            Issue.record("수정 요청이 중단되지 않았습니다.")
            _ = await updateTask.value
            return
        }

        let nextDate = original.date == "2026-12-20" ? "2026-12-21" : "2026-12-20"
        service.fetchResponse = BriefingModel(
            date: nextDate,
            recordedKidNames: original.recordedKidNames,
            kids: original.kids
        )
        await viewModel.fetchDailyBriefings()

        service.updateGate.resume()
        let isUpdated = await updateTask.value

        #expect(!isUpdated)
        #expect(viewModel.briefing?.date == nextDate)
        #expect(
            viewModel.briefing?.kids.first { $0.id == 1 }?.briefing?.content
                == original.kids.first { $0.id == 1 }?.briefing?.content
        )
    }

    @Test
    func sameDateFetchPreservesSentKidsInMockMode() async {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        await viewModel.fetchDailyBriefings()
        viewModel.markSent(kidID: 1)
        await viewModel.fetchDailyBriefings()

        #expect(viewModel.isSent(kidID: 1))
    }

    @Test
    func acceptsNewDateFetchEvenIfPreviousDateWasUpdated() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)
        await viewModel.fetchDailyBriefings()
        let original = try #require(viewModel.briefing)
        let nextDate = original.date == "2026-12-20" ? "2026-12-21" : "2026-12-20"

        service.fetchResponsesByCall[2] = BriefingModel(
            date: nextDate,
            recordedKidNames: original.recordedKidNames,
            kids: original.kids
        )
        service.suspendedFetchCalls = [2]

        let fetchTask = Task {
            defer { service.secondFetchGate.finishAttempt() }
            return await viewModel.fetchDailyBriefings()
        }
        guard await service.secondFetchGate.waitUntilSuspended() else {
            Issue.record("조회 요청이 중단되지 않았습니다.")
            _ = await fetchTask.value
            return
        }

        let isUpdated = await viewModel.updateDailyBriefing(
            briefingID: 5,
            instruction: "더 간결하게"
        )
        #expect(isUpdated)
        service.secondFetchGate.resume()
        let isApplied = await fetchTask.value

        #expect(isApplied)
        #expect(viewModel.briefing?.date == nextDate)
    }

    @Test
    func createsDraftForConfirmedKid() async throws {
        let firstKid = BriefingKidModel(
            id: 1,
            name: "김지우",
            age: 2,
            recordCount: 1,
            summary: [],
            parent: BriefingParentModel(name: "김OO", phone: "010-1234-5678"),
            briefing: BriefingMessageModel(id: 5, content: "{childName}은(는) 낮잠을 잤어요.")
        )
        let secondKid = BriefingKidModel(
            id: 2,
            name: "이하준",
            age: 3,
            recordCount: 1,
            summary: [],
            parent: BriefingParentModel(name: "이OO", phone: "010-5678-1234"),
            briefing: BriefingMessageModel(id: 6, content: "{childName}이(가) 간식을 먹었어요.")
        )
        let service = BriefingServiceSpy()
        service.fetchResponse = BriefingModel(
            date: "2026-12-20",
            recordedKidNames: [firstKid.name, secondKid.name],
            kids: [firstKid, secondKid]
        )
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()
        viewModel.selectKid(kidID: secondKid.id)

        let target = try #require(viewModel.sendTarget)
        let draft = try #require(viewModel.messageDraft(for: target))

        #expect(target.kidID == 2)
        #expect(target.kidName == "이하준")
        #expect(target.briefingID == 6)
        #expect(draft.target == target)
        #expect(draft.recipient == "010-5678-1234")
        #expect(draft.content == "이하준이 간식을 먹었어요.")
    }

    @Test
    func doesNotConfirmKidWithoutBriefingOrAfterSending() async throws {
        let viewModel = BriefingViewModel(service: MockBriefingService())
        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()

        let target = try #require(viewModel.sendTarget)
        viewModel.markSent(kidID: 1)
        #expect(viewModel.sendTarget == nil)
        #expect(viewModel.messageDraft(for: target) == nil)

        viewModel.selectKid(kidID: 2)
        #expect(viewModel.sendTarget == nil)
    }

    @Test
    func rejectsConfirmationWhenSelectedKidChanges() async throws {
        let viewModel = BriefingViewModel(service: MockBriefingService())
        await viewModel.fetchDailyBriefings()
        await viewModel.prepareDailyBriefing(kidID: 2)
        viewModel.selectInitialKid()
        let firstTarget = try #require(viewModel.sendTarget)

        viewModel.selectKid(kidID: 2)
        let secondTarget = try #require(viewModel.sendTarget)

        #expect(firstTarget.kidID != secondTarget.kidID)
        #expect(viewModel.messageDraft(for: firstTarget) == nil)
        #expect(viewModel.messageDraft(for: secondTarget) != nil)
    }

    @Test
    func completesSendingForDraftKidRatherThanCurrentSelection() async throws {
        let viewModel = BriefingViewModel(service: MockBriefingService())
        await viewModel.fetchDailyBriefings()
        await viewModel.prepareDailyBriefing(kidID: 2)
        viewModel.selectInitialKid()
        let target = try #require(viewModel.sendTarget)
        let draft = try #require(viewModel.messageDraft(for: target))

        viewModel.selectKid(kidID: 2)
        let isCompleted = viewModel.handleMessageResult(.sent, target: draft.target)

        #expect(isCompleted)
        #expect(viewModel.isSent(kidID: 1))
        #expect(!viewModel.isSent(kidID: 2))
        #expect(viewModel.lastSentKidID == 1)
    }

    @Test
    func ignoresDuplicateSendCompletionForSameDraft() async throws {
        let viewModel = BriefingViewModel(service: MockBriefingService())
        await viewModel.fetchAndSelectInitialKid()
        let target = try #require(viewModel.sendTarget)
        let draft = try #require(viewModel.messageDraft(for: target))

        let isCompleted = viewModel.handleMessageResult(.sent, target: draft.target)
        try #require(isCompleted)
        viewModel.continueBriefing()

        let isDuplicateCompleted = viewModel.handleMessageResult(.sent, target: draft.target)

        #expect(!isDuplicateCompleted)
        #expect(viewModel.selectedKidID == 2)
        #expect(viewModel.phase == .compose)
        #expect(viewModel.sentKidIDs == [1])
        #expect(viewModel.lastSentKidID == 1)
        #expect(viewModel.remainingKids.map(\.id) == [2])
    }

    @Test(arguments: [BriefingMessageResultModel.cancelled, .failed])
    func canReopenDraftAfterUnsuccessfulSend(result: BriefingMessageResultModel) async throws {
        let viewModel = BriefingViewModel(service: MockBriefingService())
        await viewModel.fetchAndSelectInitialKid()
        let target = try #require(viewModel.sendTarget)
        let draft = try #require(viewModel.messageDraft(for: target))

        let isCompleted = viewModel.handleMessageResult(result, target: draft.target)

        #expect(!isCompleted)
        #expect(viewModel.phase == .compose)
        #expect(viewModel.selectedKidID == target.kidID)
        #expect(viewModel.lastSentKidID == nil)
        #expect(viewModel.sentKidIDs.isEmpty)
        #expect(viewModel.messageDraft(for: draft.target) != nil)
    }

    @Test
    func rejectsConfirmationAndCompletionForPreviousDate() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)
        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        let target = try #require(viewModel.sendTarget)
        let original = try #require(viewModel.briefing)
        let nextDate = original.date == "2026-12-20" ? "2026-12-21" : "2026-12-20"
        service.fetchResponse = BriefingModel(
            date: nextDate,
            recordedKidNames: original.recordedKidNames,
            kids: original.kids
        )

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()

        #expect(viewModel.messageDraft(for: target) == nil)
        #expect(!viewModel.handleMessageResult(.sent, target: target))
        #expect(viewModel.sentKidIDs.isEmpty)
    }

    @Test
    func doesNotConfirmBriefingDuringRefinement() async throws {
        let service = BriefingServiceSpy()
        let viewModel = BriefingViewModel(service: service)
        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        let target = try #require(viewModel.sendTarget)
        viewModel.instruction = "더 간결하게"
        service.shouldSuspendUpdate = true

        let task = Task {
            defer { service.updateGate.finishAttempt() }
            await viewModel.refineSelectedBriefing()
        }
        guard await service.updateGate.waitUntilSuspended() else {
            Issue.record("수정 요청이 중단되지 않았습니다.")
            await task.value
            return
        }

        #expect(viewModel.sendTarget == nil)
        #expect(viewModel.messageDraft(for: target) == nil)

        service.updateGate.resume()
        await task.value

        #expect(viewModel.sendTarget != nil)
    }

    @Test
    func completesDailyBriefingFlowForAllKids() async throws {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        let isFetched = await viewModel.fetchDailyBriefings()
        #expect(isFetched)
        viewModel.selectInitialKid()
        #expect(viewModel.phase == .compose)
        #expect(viewModel.selectedKidID == 1)

        viewModel.instruction = "더 간결하게"
        await viewModel.refineSelectedBriefing()
        let firstTarget = try #require(viewModel.sendTarget)
        let firstDraft = try #require(viewModel.messageDraft(for: firstTarget))

        #expect(firstDraft.content.contains("더 간결하게"))
        #expect(viewModel.handleMessageResult(.sent, target: firstDraft.target))
        #expect(viewModel.phase == .sent)
        #expect(viewModel.lastSentKid?.parentRecipientText == "지우의 부모님에게")
        #expect(viewModel.remainingKids.map(\.id) == [2])

        viewModel.continueBriefing()
        #expect(viewModel.selectedKidID == 2)
        #expect(viewModel.phase == .compose)
        await viewModel.prepareSelectedDailyBriefing()

        let secondTarget = try #require(viewModel.sendTarget)
        let secondDraft = try #require(viewModel.messageDraft(for: secondTarget))
        #expect(firstDraft.recipient != secondDraft.recipient)
        #expect(viewModel.handleMessageResult(.sent, target: secondDraft.target))

        #expect(viewModel.phase == .allDone)
        #expect(viewModel.lastSentKid?.parentRecipientText == "하준이의 부모님에게")
        #expect(viewModel.remainingKids.isEmpty)
        #expect(viewModel.sentKidIDs == Set([1, 2]))
        #expect(viewModel.sendTarget == nil)
    }

    @Test
    func doesNotOfferSendingForKidWithoutParent() async {
        let service = BriefingServiceSpy()
        let kid = BriefingKidModel(
            id: 1,
            name: "김지우",
            age: 2,
            recordCount: 1,
            summary: [],
            parent: nil,
            briefing: BriefingMessageModel(id: 5, content: "오늘의 기록")
        )
        service.fetchResponse = BriefingModel(
            date: "2026-12-20",
            recordedKidNames: [kid.name],
            kids: [kid]
        )
        let viewModel = BriefingViewModel(service: service)

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()

        #expect(viewModel.selectedKidID == 1)
        #expect(viewModel.sendTarget == nil)
        #expect(viewModel.remainingKids.map(\.id) == [1])
    }

    @Test
    func rejectsConfirmationForDifferentBriefingID() async throws {
        let viewModel = BriefingViewModel(service: MockBriefingService())

        await viewModel.fetchDailyBriefings()
        viewModel.selectInitialKid()
        let target = try #require(viewModel.sendTarget)
        let staleTarget = BriefingSendTargetModel(
            date: target.date,
            kidID: target.kidID,
            kidName: target.kidName,
            briefingID: target.briefingID + 1
        )

        #expect(viewModel.messageDraft(for: staleTarget) == nil)
        #expect(viewModel.messageDraft(for: target) != nil)
    }

}

private final class BriefingServiceSpy {
    var shouldFailFetch = false
    var fetchResponse: BriefingModel?
    var fetchResponsesByCall: [Int: BriefingModel] = [:]
    var suspendedFetchCalls: Set<Int> = []
    var shouldFailCreate = false
    var shouldFailUpdate = false
    var updateResponse: BriefingMessageModel?
    var shouldSuspendCreate = false
    var shouldSuspendUpdate = false

    var fetchCallCount = 0
    var createCallCount = 0
    var updateCallCount = 0

    let fetchGate = BriefingRequestGate()
    let secondFetchGate = BriefingRequestGate()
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

        let call = fetchCallCount
        let response: BriefingModel
        if let configuredResponse = fetchResponsesByCall[call] ?? fetchResponse {
            response = configuredResponse
        } else {
            response = try await mockService.fetchDailyBriefings()
        }

        if suspendedFetchCalls.contains(call) {
            let gate = call == 1 ? fetchGate : secondFetchGate
            await gate.suspend()
        }

        return response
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
