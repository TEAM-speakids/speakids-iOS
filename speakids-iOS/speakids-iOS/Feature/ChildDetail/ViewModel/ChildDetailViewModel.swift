//
//  ChildDetailViewModel.swift
//  speakids-iOS
//
//  Created by bomin on 11/22/26.
//

import Foundation
import Observation

@Observable
final class ChildDetailViewModel {
    var childName = ""
    var birthDate: Date?
    var gender: ChildGenderModel?
    var parentName = ""
    var parentPhoneNumber = ""
    var relationship: ChildRelationshipModel?
    var notes = ""

    var isValidParentPhoneNumber: Bool {
        parentPhoneNumber.isValidPhoneNumber
    }

    var canSubmit: Bool {
        draft != nil
    }

    private var isSubmitting = false
    private var fetchedNotes = ""

    private var draft: ChildDraftModel? {
        let childName = childName.trimmingCharacters(in: .whitespacesAndNewlines)
        let parentName = parentName.trimmingCharacters(in: .whitespacesAndNewlines)
        let notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !childName.isEmpty,
              !parentName.isEmpty,
              isValidParentPhoneNumber,
              let birthDate,
              let gender,
              let relationship else { return nil }

        return ChildDraftModel(
            name: childName,
            birthDate: birthDate,
            gender: gender,
            parentName: parentName,
            parentPhoneNumber: parentPhoneNumber,
            relationship: relationship,
            note: notes,
            isNoteChanged: notes != fetchedNotes
        )
    }

    private let childID: Int
    private let service: any ChildServiceProtocol

    init(childID: Int, service: any ChildServiceProtocol) {
        self.childID = childID
        self.service = service
    }

    func fetchChild() async {
        guard let child = try? await service.fetchChild(childID: childID) else { return }
        childName = child.name
        birthDate = child.birthDate
        gender = child.gender
        parentName = child.parentName
        parentPhoneNumber = child.parentPhoneNumber
        relationship = child.relationship
        notes = child.note
        fetchedNotes = child.note.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func updateChild() async -> Bool {
        guard !isSubmitting, let draft else { return false }

        isSubmitting = true
        defer { isSubmitting = false }

        return (try? await service.updateChild(childID: childID, draft)) != nil
    }
}
