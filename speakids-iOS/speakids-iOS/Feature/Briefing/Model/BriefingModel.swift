//
//  BriefingModel.swift
//  speakids-iOS
//
//  Created by Seoyoung Lee on 11/22/26.
//

import Foundation

struct BriefingModel {
    let date: String
    let recordedKidNames: [String]
    var kids: [BriefingKidModel]
}

struct BriefingKidModel: Identifiable {
    let id: Int
    let name: String
    let age: Int
    let recordCount: Int
    let summary: [BriefingSummaryItemModel]
    let parent: BriefingParentModel?
    var briefing: BriefingMessageModel?

    var summaryRows: [[BriefingSummaryItemModel]] {
        stride(from: 0, to: summary.count, by: 2).map { index in
            Array(summary[index..<min(index + 2, summary.count)])
        }
    }

    var briefingContent: String? {
        briefing.map { BriefingNameFormatter.resolve($0.content, childName: name) }
    }

    var parentRecipientText: String {
        guard !name.isEmpty else { return "부모님에게" }

        let givenName = String(name.dropFirst())
        let displayName = givenName.isEmpty ? name : givenName
        let particle = BriefingNameFormatter.hasFinalConsonant(displayName) ? "이의" : "의"
        return "\(displayName)\(particle) 부모님에게"
    }
}

struct BriefingSummaryItemModel {
    let category: CareRecordCategoryModel
    let count: Int
}

struct BriefingParentModel {
    let name: String
    let phone: String
}

struct BriefingMessageModel {
    let id: Int
    let content: String
}

struct BriefingSendTargetModel: Hashable {
    let date: String
    let kidID: Int
    let kidName: String
    let briefingID: Int
}

struct BriefingMessageDraftModel: Identifiable {
    let target: BriefingSendTargetModel
    let recipient: String
    let content: String

    var id: BriefingSendTargetModel { target }
}

enum BriefingMessageResultModel {
    case sent
    case cancelled
    case failed
}

struct BriefingPreparationKeyModel: Equatable {
    let date: String
    let kidID: Int
}

enum BriefingPhaseModel: Equatable {
    case compose
    case sent
    case allDone
}

private enum BriefingNameFormatter {
    static func resolve(_ content: String, childName: String) -> String {
        let hasFinalConsonant = hasFinalConsonant(childName)

        return content
            .replacingOccurrences(
                of: "{childName}은(는)",
                with: childName + (hasFinalConsonant ? "은" : "는")
            )
            .replacingOccurrences(
                of: "{childName}이(가)",
                with: childName + (hasFinalConsonant ? "이" : "가")
            )
            .replacingOccurrences(
                of: "{childName}을(를)",
                with: childName + (hasFinalConsonant ? "을" : "를")
            )
            .replacingOccurrences(
                of: "{childName}과(와)",
                with: childName + (hasFinalConsonant ? "과" : "와")
            )
            .replacingOccurrences(of: "{childName}", with: childName)
    }

    static func hasFinalConsonant(_ name: String) -> Bool {
        guard let scalar = name.unicodeScalars.last else { return false }
        return (0xAC00...0xD7A3).contains(scalar.value)
            && (scalar.value - 0xAC00) % 28 != 0
    }
}
