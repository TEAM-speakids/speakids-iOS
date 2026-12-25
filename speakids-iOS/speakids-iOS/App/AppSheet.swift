//
//  AppSheet.swift
//  speakids-iOS
//
//  Created by h2e on 11/22/26.
//

enum AppSheet: Equatable {
    case voiceInput(teacherName: String)
    case childDelete(child: ChildModel)
    case briefingSendConfirm(target: BriefingSendTargetModel)

    var isCentered: Bool {
        switch self {
        case .voiceInput:
            return false
        case .childDelete, .briefingSendConfirm:
            return true
        }
    }
}
