//
//  ToastPresenter.swift
//  speakids-iOS
//
//  Created by h2e on 12/30/26.
//

import Observation

@Observable
final class ToastPresenter {
    private(set) var message: String?

    private var dismissTask: Task<Void, Never>?

    func show(_ message: String) {
        dismissTask?.cancel()
        self.message = message
        dismissTask = Task {
            try? await Task.sleep(for: Limit.duration)
            guard !Task.isCancelled else { return }
            self.message = nil
        }
    }
}

private extension ToastPresenter {
    enum Limit {
        static let duration: Duration = .seconds(2)
    }
}
