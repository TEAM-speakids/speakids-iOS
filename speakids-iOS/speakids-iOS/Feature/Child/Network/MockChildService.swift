//
//  MockChildService.swift
//  speakids-iOS
//
//  Created by h2e on 11/22/26.
//

import Foundation

struct MockChildService {
    private static let children = [
        ChildModel(id: 1, name: "김우진"),
        ChildModel(id: 2, name: "김준혁"),
        ChildModel(id: 3, name: "신예준"),
        ChildModel(id: 4, name: "이하연")
    ]
}

extension MockChildService: ChildServiceProtocol {
    func fetchChildren(keyword: String?) async throws -> [ChildModel] {
        guard let keyword else { return Self.children }
        return Self.children.filter { $0.name.contains(keyword) }
    }

    func fetchChild(childID: Int) async throws -> ChildDetailModel {
        guard let child = Self.children.first(where: { $0.id == childID }) else {
            throw NetworkError.emptyData
        }

        return ChildDetailModel(
            id: child.id,
            name: child.name,
            birthDate: Date(timeIntervalSince1970: 1647302400),
            gender: .male,
            parentName: "김민수",
            parentPhoneNumber: "010-1111-2222",
            relationship: .father,
            note: "우유 알레르기가 있습니다."
        )
    }

    func createChild(_ draft: ChildDraftModel) async throws -> Int {
        5
    }

    func updateChild(childID: Int, _ draft: ChildDraftModel) async throws {}

    func deleteChild(childID: Int) async throws {}
}
