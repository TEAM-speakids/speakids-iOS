//
//  CareRecordMapperTests.swift
//  speakids-iOSTests
//
//  Created by h2e on 12/27/26.
//

import Foundation
import Testing

@testable import speakids_iOS

struct CareRecordMapperTests {
    @Test
    func mapsRecordFields() throws {
        let records = CareRecordMapper.map(try decode(Fixture.records()))
        let record = try #require(records.first)

        #expect(records.count == 1)
        #expect(record.id == 10)
        #expect(record.childID == 1)
        #expect(record.childName == "김지우")
    }

    @Test(arguments: [
        ("FEEDING", CareRecordCategoryModel.feeding),
        ("MEAL", .meal),
        ("SLEEP", .sleep),
        ("DIAPER", .diaper),
        ("PLAY", .play),
        ("HEALTH", .health)
    ])
    func mapsCategory(serverValue: String, expected: CareRecordCategoryModel) throws {
        let records = CareRecordMapper.map(try decode(Fixture.records(category: serverValue)))

        #expect(records.first?.category == expected)
    }

    @Test
    func keepsRecordWithoutCategoryWhenServerValueIsUnknown() throws {
        let records = CareRecordMapper.map(try decode(Fixture.records(category: "UNKNOWN")))
        let record = try #require(records.first)

        #expect(record.id == 10)
        #expect(record.category == nil)
    }

    @Test
    func mapsRecordedAtInSeoulTime() throws {
        let records = CareRecordMapper.map(
            try decode(Fixture.records(recordedAt: "2026-12-14T12:30:00"))
        )

        #expect(records.first?.recordedAt == Date(timeIntervalSince1970: 1_797_219_000))
    }

    @Test
    func ignoresFractionalSecondsOfRecordedAt() throws {
        let records = CareRecordMapper.map(
            try decode(Fixture.records(recordedAt: "2026-12-14T12:30:00.123456"))
        )

        #expect(records.first?.recordedAt == Date(timeIntervalSince1970: 1_797_219_000))
    }

    @Test
    func leavesRecordedAtEmptyWhenFormatIsInvalid() throws {
        let records = CareRecordMapper.map(try decode(Fixture.records(recordedAt: "어제")))
        let record = try #require(records.first)

        #expect(record.recordedAt == nil)
    }

    @Test
    func mapsEmptyRecords() throws {
        let records = CareRecordMapper.map(try decode(Fixture.emptyRecords))

        #expect(records.isEmpty)
    }

    @Test
    func mapsDraftToRequestWithServerKeys() throws {
        let draft = CareRecordDraftModel(childID: 1, category: .meal, text: "밥을 잘 먹었어요")
        let json = try encode(CareRecordMapper.map(draft))

        #expect(json["kidId"] as? Int == 1)
        #expect(json["category"] as? String == "MEAL")
        #expect(json["text"] as? String == "밥을 잘 먹었어요")
    }

    @Test
    func omitsChildAndCategoryWhenDraftHasNone() throws {
        let draft = CareRecordDraftModel(text: "지우 밥을 잘 먹었어요")
        let json = try encode(CareRecordMapper.map(draft))

        #expect(json["kidId"] == nil)
        #expect(json["category"] == nil)
        #expect(json["text"] as? String == "지우 밥을 잘 먹었어요")
    }

    private func decode(_ json: String) throws -> CareRecordsResponseDTO {
        try JSONDecoder().decode(CareRecordsResponseDTO.self, from: Data(json.utf8))
    }

    private func encode(_ request: CreateCareRecordRequestDTO) throws -> [String: Any] {
        let data = try JSONEncoder().encode(request)
        return try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
}

private enum Fixture {
    static let emptyRecords = """
    { "records": [] }
    """

    static func records(
        category: String = "MEAL",
        recordedAt: String = "2026-12-14T12:30:00"
    ) -> String {
        """
        {
          "records": [
            {
              "recordId": 10,
              "kidId": 1,
              "kidName": "김지우",
              "category": "\(category)",
              "recordedAt": "\(recordedAt)"
            }
          ]
        }
        """
    }
}
