//
//  UpdateChildRequestDTO.swift
//  speakids-iOS
//
//  Created by bomin on 11/22/26.
//

struct UpdateChildRequestDTO: Encodable {
    let name: String?
    let birthDate: String?
    let gender: String?
    let parent: Parent?
    let note: String?
    let isNoteChanged: Bool

    enum CodingKeys: String, CodingKey {
        case name
        case birthDate
        case gender
        case parent
        case note
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(name, forKey: .name)
        try container.encodeIfPresent(birthDate, forKey: .birthDate)
        try container.encodeIfPresent(gender, forKey: .gender)
        try container.encodeIfPresent(parent, forKey: .parent)
        if isNoteChanged {
            try container.encode(note, forKey: .note)
        }
    }
}

extension UpdateChildRequestDTO {
    struct Parent: Encodable {
        let name: String?
        let phone: String?
        let relationship: String?
    }
}
