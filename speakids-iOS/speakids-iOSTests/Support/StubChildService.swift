//
//  StubChildService.swift
//  speakids-iOSTests
//
//  Created by h2e on 12/28/26.
//

@testable import speakids_iOS

final class StubChildService {
    var isFailing = false

    private let children: [ChildModel]

    init(children: [ChildModel]) {
        self.children = children
    }
}

extension StubChildService: ChildServiceProtocol {
    func fetchChildren(keyword: String?) async throws -> [ChildModel] {
        guard !isFailing else { throw TestError.failed }
        return children
    }

    func fetchChild(childID: Int) async throws -> ChildDetailModel {
        throw TestError.unused
    }

    func createChild(_ draft: ChildDraftModel) async throws -> Int {
        throw TestError.unused
    }

    func updateChild(childID: Int, _ draft: ChildDraftModel) async throws {
        throw TestError.unused
    }

    func deleteChild(childID: Int) async throws {
        throw TestError.unused
    }
}
