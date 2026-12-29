//
//  RecordInputViewModelTests.swift
//  speakids-iOSTests
//
//  Created by h2e on 12/28/26.
//

import Testing

@testable import speakids_iOS

struct RecordInputViewModelTests {
    private let jiwoo = ChildModel(id: 1, name: "김지우")
    private let childService: StubChildService
    private let careRecordService = SpyCareRecordService()

    init() {
        childService = StubChildService(children: [jiwoo])
    }

    @Test
    func canSaveWhenChildCategoryAndContentAreFilled() {
        let viewModel = makeFilledViewModel()

        #expect(viewModel.canSave)
    }

    @Test
    func cannotSaveWithoutChild() {
        let viewModel = makeFilledViewModel()

        viewModel.selectedChild = nil

        #expect(!viewModel.canSave)
    }

    @Test
    func cannotSaveWithoutCategory() {
        let viewModel = makeViewModel()

        viewModel.selectedChild = jiwoo
        viewModel.content = "밥을 잘 먹었어요"

        #expect(!viewModel.canSave)
    }

    @Test(arguments: ["", "  \n"])
    func cannotSaveWhenContentIsBlank(content: String) {
        let viewModel = makeFilledViewModel()

        viewModel.content = content

        #expect(!viewModel.canSave)
    }

    @Test
    func savesTrimmedContentWithSelectedChildAndCategory() async throws {
        let viewModel = makeFilledViewModel()
        viewModel.content = "  밥을 잘 먹었어요\n"

        let isSaved = await viewModel.saveRecord()
        let draft = try #require(careRecordService.drafts.first)

        #expect(isSaved)
        #expect(careRecordService.drafts.count == 1)
        #expect(draft.childID == 1)
        #expect(draft.category == .meal)
        #expect(draft.text == "밥을 잘 먹었어요")
    }

    @Test
    func requestsNothingWhenRecordCannotBeSaved() async {
        let viewModel = makeViewModel()

        let isSaved = await viewModel.saveRecord()

        #expect(!isSaved)
        #expect(careRecordService.drafts.isEmpty)
    }

    @Test
    func returnsFalseWhenSavingFails() async {
        let viewModel = makeFilledViewModel(
            careRecordService: SpyCareRecordService(failingChildIDs: [1])
        )

        let isSaved = await viewModel.saveRecord()

        #expect(!isSaved)
    }

    @Test
    func ignoresSaveWhileSaving() async {
        let careRecordService = SuspendedCareRecordService()
        let viewModel = makeFilledViewModel(careRecordService: careRecordService)

        let firstSave = Task {
            await viewModel.saveRecord()
        }
        await waitUntil { careRecordService.requestCount == 1 }
        let isSavedAgain = await viewModel.saveRecord()
        careRecordService.finish()
        let isSaved = await firstSave.value

        #expect(isSaved)
        #expect(!isSavedAgain)
        #expect(careRecordService.requestCount == 1)
    }

    @Test
    func cannotSaveWhileSaving() async {
        let careRecordService = SuspendedCareRecordService()
        let viewModel = makeFilledViewModel(careRecordService: careRecordService)

        let save = Task {
            await viewModel.saveRecord()
        }
        await waitUntil { careRecordService.requestCount == 1 }
        let canSaveWhileSaving = viewModel.canSave
        careRecordService.finish()
        _ = await save.value

        #expect(!canSaveWhileSaving)
        #expect(viewModel.canSave)
    }

    @Test
    func fetchesChildren() async {
        let viewModel = makeViewModel()

        await viewModel.fetchChildren()

        #expect(viewModel.children == [jiwoo])
        #expect(viewModel.hasFetchedChildren)
    }

    @Test
    func doesNotMarkChildrenFetchedWhenFetchingFails() async {
        let viewModel = makeViewModel()

        childService.isFailing = true
        await viewModel.fetchChildren()

        #expect(viewModel.children.isEmpty)
        #expect(!viewModel.hasFetchedChildren)
    }

    @Test
    func keepsChildrenWhenFetchingFails() async {
        let viewModel = makeViewModel()

        await viewModel.fetchChildren()
        childService.isFailing = true
        await viewModel.fetchChildren()

        #expect(viewModel.children == [jiwoo])
    }

    private func makeViewModel() -> RecordInputViewModel {
        RecordInputViewModel(childService: childService, careRecordService: careRecordService)
    }

    private func makeFilledViewModel() -> RecordInputViewModel {
        makeFilledViewModel(careRecordService: careRecordService)
    }

    private func makeFilledViewModel(
        careRecordService: any CareRecordServiceProtocol
    ) -> RecordInputViewModel {
        let viewModel = RecordInputViewModel(
            childService: childService,
            careRecordService: careRecordService
        )
        viewModel.selectedChild = jiwoo
        viewModel.selectCategory(.meal)
        viewModel.content = "밥을 잘 먹었어요"
        return viewModel
    }
}

private final class SuspendedCareRecordService {
    private(set) var requestCount = 0

    private var continuation: CheckedContinuation<Void, Never>?

    func finish() {
        continuation?.resume()
        continuation = nil
    }
}

extension SuspendedCareRecordService: CareRecordServiceProtocol {
    func createCareRecords(_ draft: CareRecordDraftModel) async throws -> [CareRecordModel] {
        requestCount += 1
        guard requestCount == 1 else { return [] }
        await withCheckedContinuation { continuation in
            self.continuation = continuation
        }
        return []
    }
}
