//
//  HomeMapperTests.swift
//  speakids-iOSTests
//
//  Created by h2e on 12/14/26.
//

import Foundation
import Testing

@testable import speakids_iOS

struct HomeMapperTests {
    @Test
    func mapsTeacherNameAndUnrecordedChildren() throws {
        let model = HomeMapper.map(try decode(Fixture.home))

        #expect(model.teacherName == "김선생")
        #expect(model.unrecordedChildren.map(\.id) == [1, 2])
        #expect(model.unrecordedChildren.map(\.name) == ["하준", "서아"])
    }

    @Test
    func mapsRecordCategoryAndTime() throws {
        let model = HomeMapper.map(try decode(Fixture.home))
        let record = try #require(model.records.first)

        #expect(record.id == 10)
        #expect(record.childName == "하준")
        #expect(record.category == .meal)
        #expect(record.recordedAt == Date(timeIntervalSince1970: 1_797_219_000))
    }

    @Test
    func dropsRecordWithUnknownCategory() throws {
        let model = HomeMapper.map(try decode(Fixture.home))

        #expect(model.records.map(\.id) == [10])
    }

    private func decode(_ json: String) throws -> HomeResponseDTO {
        try JSONDecoder().decode(HomeResponseDTO.self, from: Data(json.utf8))
    }
}

private enum Fixture {
    static let home = """
    {
      "name": "김선생",
      "unrecordedKids": [
        { "kidId": 1, "kidName": "하준" },
        { "kidId": 2, "kidName": "서아" }
      ],
      "todayRecords": [
        {
          "recordId": 10,
          "kidName": "하준",
          "colorId": 3,
          "category": "MEAL",
          "createdAt": "2026-12-14T12:30:00"
        },
        {
          "recordId": 11,
          "kidName": "서아",
          "colorId": 1,
          "category": "UNKNOWN",
          "createdAt": "2026-12-14T13:00:00"
        }
      ]
    }
    """
}
