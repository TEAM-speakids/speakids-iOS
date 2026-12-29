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
                .padding(.top, Metric.profileTopPadding)

            Text("문자를 전송 할까요?")
                .typography(.subHeader1)
                .foregroundStyle(.textBlack)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, Metric.titleTopPadding)

            Text("메시지는 저장된 정보의 연락처로 전송돼요")
                .typography(.caption1)
                .foregroundStyle(.disabled150)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, Metric.messageTopPadding)

            HStack(spacing: Metric.buttonSpacing) {
                BriefingModalButtonView(title: "취소", appearance: .secondary) {
                    router.dismissSheet()
                }
                BriefingModalButtonView(title: "전송", appearance: .primary) {
                    onConfirm()
                }
            }
            .padding(.top, Metric.buttonTopPadding)
        }
        .padding(.horizontal, Metric.horizontalPadding)
        .padding(.bottom, Metric.bottomPadding)
        .frame(maxWidth: Metric.maxWidth)
        .background(.baseWhite)
        .clipShape(RoundedRectangle(cornerRadius: Metric.cornerRadius))
        .padding(.horizontal, Metric.horizontalPadding)
    }
}

private enum Metric {
    static let profileTopPadding: CGFloat = 50
    static let titleTopPadding: CGFloat = 27
    static let messageTopPadding: CGFloat = 4
    static let buttonSpacing: CGFloat = 15
    static let buttonTopPadding: CGFloat = 21
    static let horizontalPadding: CGFloat = 20
    static let bottomPadding: CGFloat = 15
    static let maxWidth: CGFloat = 331
    static let cornerRadius: CGFloat = 30
}
