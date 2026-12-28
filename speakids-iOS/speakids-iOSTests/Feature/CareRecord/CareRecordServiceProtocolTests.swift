//
//  CareRecordServiceProtocolTests.swift
//  speakids-iOSTests
//
//  Created by h2e on 12/27/26.
//

import Testing

@testable import speakids_iOS

struct CareRecordServiceProtocolTests {
    private let jiwoo = ChildModel(id: 1, name: "김지우")
    private let hajun = ChildModel(id: 2, name: "이하준")

    @Test
    func createsRecordForEachMentionedChildInSpokenOrder() async {
        let service = SpyCareRecordService()
        let text = "하준이랑 지우 같이 놀았어요"

        let records = await service.createCareRecords(
            fromSpokenText: text,
            mentioning: [jiwoo, hajun]
        )

        #expect(service.drafts.map(\.childID) == [2, 1])
        #expect(records.map(\.childID) == [2, 1])
    }

    @Test
    func sendsWholeTextWithoutCategory() async throws {
        let service = SpyCareRecordService()
        let text = "지우 밥을 잘 먹었어요"

        _ = await service.createCareRecords(fromSpokenText: text, mentioning: [jiwoo, hajun])
        let draft = try #require(service.drafts.first)

        #expect(draft.text == text)
        #expect(draft.category == nil)
    }

    @Test
    func createsNothingWhenNoChildIsMentioned() async {
        let service = SpyCareRecordService()

        let records = await service.createCareRecords(
            fromSpokenText: "오늘 날씨 좋아요",
            mentioning: [jiwoo, hajun]
        )

        #expect(service.drafts.isEmpty)
        #expect(records.isEmpty)
    }

    @Test
    func keepsOtherRecordsWhenOneChildFails() async {
        let service = SpyCareRecordService(failingChildIDs: [2])

        let records = await service.createCareRecords(
            fromSpokenText: "하준이랑 지우 같이 놀았어요",
            mentioning: [jiwoo, hajun]
        )

        #expect(service.drafts.map(\.childID) == [2, 1])
        #expect(records.map(\.childID) == [1])
    }

    @Test
    func returnsNothingWhenEveryChildFails() async {
        let service = SpyCareRecordService(failingChildIDs: [1, 2])

        let records = await service.createCareRecords(
            fromSpokenText: "하준이랑 지우 같이 놀았어요",
            mentioning: [jiwoo, hajun]
        )

        #expect(records.isEmpty)
    }
}

private final class SpyCareRecordService {
    private(set) var drafts: [CareRecordDraftModel] = []

    private let failingChildIDs: Set<Int>

    init(failingChildIDs: Set<Int> = []) {
        self.failingChildIDs = failingChildIDs
    }
}

extension SpyCareRecordService: CareRecordServiceProtocol {
    func createCareRecords(_ draft: CareRecordDraftModel) async throws -> [CareRecordModel] {
        drafts.append(draft)

        guard let childID = draft.childID, !failingChildIDs.contains(childID) else {
            throw SpyError.failed
        }
        return [
            CareRecordModel(
                id: childID,
                childID: childID,
                childName: "",
                category: draft.category,
                recordedAt: nil
            )
        ]
    }
}

private enum SpyError: Error {
    case failed
}
