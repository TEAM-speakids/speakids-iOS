//
//  SpyCareRecordService.swift
//  speakids-iOSTests
//
//  Created by h2e on 12/28/26.
//

@testable import speakids_iOS

final class SpyCareRecordService {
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
            throw TestError.failed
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
