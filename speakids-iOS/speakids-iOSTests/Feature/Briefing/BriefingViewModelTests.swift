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
}

private final class BriefingServiceSpy {
    var shouldFailFetch = false
    var fetchCallCount = 0
    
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
        try await mockService.createDailyBriefing(
            kidID: kidID,
            date: date
        )
    }

    func updateDailyBriefing(
        briefingID: Int,
        instruction: String
    ) async throws -> BriefingMessageModel {
        try await mockService.updateDailyBriefing(
            briefingID: briefingID,
            instruction: instruction
        )
    }
}

private enum MockBriefingError: Error {
    case requestFailed
}
