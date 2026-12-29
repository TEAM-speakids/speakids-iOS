//
//  BriefingMessageComposeView.swift
//  speakids-iOS
//
//  Created by Seoyoung Lee on 11/22/26.
//

import MessageUI
import SwiftUI

struct BriefingMessageComposeView: UIViewControllerRepresentable {
    let recipient: String
    let content: String
    let onFinish: (BriefingMessageResultModel) -> Void

    static var canSendText: Bool {
        MFMessageComposeViewController.canSendText()
    }

    final class Coordinator: NSObject, MFMessageComposeViewControllerDelegate {
        private let onFinish: (BriefingMessageResultModel) -> Void

        init(onFinish: @escaping (BriefingMessageResultModel) -> Void) {
            self.onFinish = onFinish
        }

        func messageComposeViewController(
            _ controller: MFMessageComposeViewController,
            didFinishWith result: MessageComposeResult
        ) {
            switch result {
            case .sent:
                onFinish(.sent)
            case .cancelled:
                onFinish(.cancelled)
            case .failed:
                onFinish(.failed)
            @unknown default:
                onFinish(.failed)
            }
        }
    }

    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let controller = MFMessageComposeViewController()
        controller.recipients = [recipient]
        controller.body = content
        controller.messageComposeDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(
        _ controller: MFMessageComposeViewController,
        context: Context
    ) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }
}
