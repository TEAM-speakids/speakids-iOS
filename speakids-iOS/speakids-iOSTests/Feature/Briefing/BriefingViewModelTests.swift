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
        #expect(viewModel.generatingKidID == nil)
        #expect(viewModel.refiningBriefingID == nil)
        #expect(viewModel.sentKidIDs.isEmpty)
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
}

private final class BriefingServiceSpy {
    var shouldFailFetch = false
    var shouldFailCreate = false
    var shouldFailUpdate = false

    var fetchCallCount = 0
    var createCallCount = 0
    var updateCallCount = 0
    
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
        
        return try await mockService.updateDailyBriefing(
            briefingID: briefingID,
            instruction: instruction
        )
    }
}

private enum MockBriefingError: Error {
    case requestFailed
}
