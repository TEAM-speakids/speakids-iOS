//
//  HomeViewModelTests.swift
//  speakids-iOSTests
//
//  Created by dayeon on 1/2/27.
//

import Foundation
import Testing

@testable import speakids_iOS

struct HomeViewModelTests {
    private let service = StubHomeService(result: .success(Fixture.home))

    @Test
    func startsEmptyBeforeFetch() {
        let viewModel = HomeViewModel(service: service)

        #expect(viewModel.home == nil)
        #expect(!viewModel.hasFetched)
    }

    @Test
    func fetchesHomeSuccessfully() async throws {
        let viewModel = HomeViewModel(service: service)

        await viewModel.fetchHome()
        let home = try #require(viewModel.home)

        #expect(viewModel.hasFetched)
        #expect(home.teacherName == "김선생")
        #expect(home.unrecordedChildren.map(\.id).sorted() == [1, 2, 3])
    }

    @Test
    func sortsRecordsByLatestFirst() async throws {
        let viewModel = HomeViewModel(service: service)

        await viewModel.fetchHome()
        let home = try #require(viewModel.home)

        #expect(home.records.map(\.id) == [12, 10, 11])
    }

    @Test
    func setsHasFetchedWhenFetchFails() async {
        service.result = .failure(TestError.failed)
        let viewModel = HomeViewModel(service: service)

        await viewModel.fetchHome()

        #expect(viewModel.home == nil)
        #expect(viewModel.hasFetched)
    }

    @Test
    func preservesHomeWhenRefetchFails() async throws {
        let viewModel = HomeViewModel(service: service)

        await viewModel.fetchHome()
        service.result = .failure(TestError.failed)
        await viewModel.fetchHome()
        let home = try #require(viewModel.home)

        #expect(home.teacherName == "김선생")
        #expect(home.records.count == 3)
    }

    @Test(arguments: [(9, "오전 9:05"), (15, "오후 3:05")])
    func formatsTimeInKorean(hour: Int, expected: String) throws {
        let viewModel = HomeViewModel(service: service)
        let components = DateComponents(year: 2027, month: 1, day: 2, hour: hour, minute: 5)
        let date = try #require(Calendar(identifier: .gregorian).date(from: components))

        #expect(viewModel.timeText(for: date) == expected)
    }
}

private enum Fixture {
    static let home = HomeModel(
        teacherName: "김선생",
        unrecordedChildren: [
            HomeChildModel(id: 1, name: "하준"),
            HomeChildModel(id: 2, name: "서아"),
            HomeChildModel(id: 3, name: "지우")
        ],
        records: [
            record(id: 10, recordedAt: Date(timeIntervalSince1970: 2_000)),
            record(id: 11, recordedAt: Date(timeIntervalSince1970: 1_000)),
            record(id: 12, recordedAt: Date(timeIntervalSince1970: 3_000))
        ]
    )

    private static func record(id: Int, recordedAt: Date) -> HomeRecordModel {
        HomeRecordModel(
            id: id,
            childName: "하준",
            colorID: 1,
            category: .meal,
            recordedAt: recordedAt
        )
    }
}

private final class StubHomeService {
    var result: Result<HomeModel, any Error>

    init(result: Result<HomeModel, any Error>) {
        self.result = result
    }
}

extension StubHomeService: HomeServiceProtocol {
    func fetchHome() async throws -> HomeModel {
        try result.get()
    }
}
