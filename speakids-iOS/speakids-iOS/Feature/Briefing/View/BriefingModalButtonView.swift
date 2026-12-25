//
//  BriefingModalButtonView.swift
//  speakids-iOS
//
//  Created by Seoyoung Lee on 11/22/26.
//

import SwiftUI

struct BriefingModalButtonView: View {
    private let title: String
    private let appearance: ButtonAppearance
    private let action: () -> Void

    init(
        title: String,
        appearance: ButtonAppearance,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.appearance = appearance
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .typography(.subHeader2)
                .foregroundStyle(appearance == .secondary ? .textBlack : .baseWhite)
                .frame(maxWidth: .infinity)
                .frame(height: Metric.height)
                .background(appearance == .secondary ? .gray100 : .primary400)
                .clipShape(RoundedRectangle(cornerRadius: Metric.cornerRadius))
                .contentShape(RoundedRectangle(cornerRadius: Metric.cornerRadius))
        }
        .buttonStyle(.plain)
    }
}

private enum Metric {
    static let height: CGFloat = 45
    static let cornerRadius: CGFloat = 10
}
