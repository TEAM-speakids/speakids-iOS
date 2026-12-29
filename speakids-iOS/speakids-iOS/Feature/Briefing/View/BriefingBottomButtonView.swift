//
//  BriefingBottomButtonView.swift
//  speakids-iOS
//
//  Created by Seoyoung Lee on 11/22/26.
//

import SwiftUI

struct BriefingBottomButtonView: View {
    private let title: String
    private let isEnabled: Bool
    private let action: () -> Void

    init(
        title: String,
        isEnabled: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.isEnabled = isEnabled
        self.action = action
    }

    var body: some View {
        FullWidthButton(
            title: title,
            textStyle: .subHeader1,
            isEnabled: isEnabled,
            action: action
        )
        .padding(.horizontal, Metric.horizontalPadding)
        .padding(.top, Metric.topPadding)
        .padding(.bottom, Metric.bottomPadding)
        .background(.baseWhite)
    }
}

private enum Metric {
    static let horizontalPadding: CGFloat = 24
    static let topPadding: CGFloat = 9
    static let bottomPadding: CGFloat = 15
}
