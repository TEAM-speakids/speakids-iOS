//
//  BriefingSendConfirmModalView.swift
//  speakids-iOS
//
//  Created by Seoyoung Lee on 12/26/26.
//

import SwiftUI

struct BriefingSendConfirmModalView: View {
    @Environment(AppRouter.self) private var router

    let target: BriefingSendTargetModel
    let onConfirm: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ProfileCard(childID: target.kidID, name: target.kidName, size: .extraLarge)
                .padding(.top, 50)

            Text("문자를 전송 할까요?")
                .typography(.subHeader1)
                .foregroundStyle(.textBlack)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 27)

            Text("메시지는 저장된 정보의 연락처로 전송돼요")
                .typography(.caption1)
                .foregroundStyle(.disabled150)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 4)

            HStack(spacing: 15) {
                BriefingModalButtonView(title: "취소", appearance: .secondary) {
                    router.dismissSheet()
                }
                BriefingModalButtonView(title: "전송", appearance: .primary) {
                    onConfirm()
                }
            }
            .padding(.top, 21)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 15)
        .frame(maxWidth: 331)
        .background(.baseWhite)
        .clipShape(RoundedRectangle(cornerRadius: 30))
        .padding(.horizontal, 20)
    }
}
