//
//  HomeViewModel.swift
//  speakids-iOS
//
//  Created by dayeon on 11/22/26.
//

import Foundation
import Observation

@Observable
final class HomeViewModel {
    private(set) var home: HomeModel?
    private(set) var hasFetched = false

    var todayText: String {
        Self.dateFormatter.string(from: Date())
    }

    private let service: any HomeServiceProtocol

    init(service: any HomeServiceProtocol) {
        self.service = service
    }

    func fetchHome() async {
        defer { hasFetched = true }

        guard let home = try? await service.fetchHome() else { return }
        self.home = HomeModel(
            teacherName: home.teacherName,
            unrecordedChildren: home.unrecordedChildren.shuffled(),
            records: home.records.sorted { $0.recordedAt > $1.recordedAt }
        )
    }

    func timeText(for date: Date) -> String {
        Self.timeFormatter.string(from: date)
    }
}

private extension HomeViewModel {
    static let dateFormatter = makeFormatter(format: Format.today)
    static let timeFormatter = makeFormatter(format: Format.time)

    static func makeFormatter(format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: Format.localeIdentifier)
        formatter.dateFormat = format
        return formatter
    }
}

private extension HomeViewModel {
    enum Format {
        static let today = "M월 d일 EEEE"
        static let time = "a h:mm"
        static let localeIdentifier = "ko_KR"
    }
}
