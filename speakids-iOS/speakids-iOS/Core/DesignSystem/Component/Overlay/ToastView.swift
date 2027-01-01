//
//  ToastView.swift
//  speakids-iOS
//
//  Created by h2e on 12/30/26.
//

import SwiftUI

struct ToastView: View {
    private let message: String

    init(message: String) {
        self.message = message
    }

    var body: some View {
        Text(message)
            .typography(.body5)
            .foregroundStyle(.baseWhite)
            .multilineTextAlignment(.center)
            .padding(.horizontal, Metric.horizontalPadding)
            .padding(.vertical, Metric.verticalPadding)
            .frame(maxWidth: .infinity)
            .background(.textBlack.opacity(Metric.backgroundOpacity))
            .clipShape(RoundedRectangle(cornerRadius: Metric.cornerRadius))
            .padding(.horizontal, Metric.outerHorizontalPadding)
    }
}

private extension ToastView {
    enum Metric {
        static let horizontalPadding: CGFloat = 16
        static let verticalPadding: CGFloat = 14
        static let outerHorizontalPadding: CGFloat = 24
        static let cornerRadius: CGFloat = 15
        static let backgroundOpacity: Double = 0.9
    }
}
