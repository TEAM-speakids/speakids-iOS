//
//  BriefingViewModel.swift
//  speakids-iOS
//
//  Created by Seoyoung Lee on 11/22/26.
//

import Foundation
import Observation

@Observable
final class BriefingViewModel {
    private(set) var briefing: BriefingModel?
    private(set) var hasFetched = false
    private(set) var generatingKidID: Int?
    private(set) var refiningBriefingID: Int?
    private(set) var sentKidIDs: Set<Int> = []
    private(set) var selectedKidID: Int?
    private(set) var phase: BriefingPhaseModel = .compose
    private(set) var lastSentKidID: Int?
    var instruction = "" {
        didSet { instructionRevision += 1 }
    }

    var canRefine: Bool {
        phase == .compose
            && selectedKid?.briefing != nil
            && generatingKidID == nil
            && refiningBriefingID == nil
            && !instruction.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var selectedKid: BriefingKidModel? {
        briefing?.kids.first(where: { $0.id == selectedKidID })
    }

    var lastSentKid: BriefingKidModel? {
        briefing?.kids.first(where: { $0.id == lastSentKidID })
    }

    var remainingKids: [BriefingKidModel] {
        briefing?.kids.filter { !isSent(kidID: $0.id) } ?? []
    }

    var isMockPreview: Bool { service.isMock }
    var briefingDateText: String {
        guard let date = briefing?.date else { return "" }
        let components = date.split(separator: "-")
        guard components.count == 3,
              let month = Int(components[1]),
              let day = Int(components[2])
        else { return date }
        return "\(components[0])년 \(month)월 \(day)일"
    }

    private var requestedDateString: String?
    private var latestFetchRequestID = 0
    private var instructionRevision = 0

    private let service: any BriefingServiceProtocol

    init(service: any BriefingServiceProtocol) {
        self.service = service
    }

    func fetchDailyBriefings() async {
        latestFetchRequestID += 1
        let requestID = latestFetchRequestID
        defer { hasFetched = true }

        guard let briefing = try? await service.fetchDailyBriefings() else {
            return
        }
        guard latestFetchRequestID == requestID else { return }
        if requestedDateString != briefing.date {
            instruction = ""
        }
        self.briefing = briefing
        requestedDateString = briefing.date
        if service.isMock {
            sentKidIDs = []
        } else {
            let storedIDs = UserDefaults.standard.array(forKey: sentKey(for: briefing.date)) as? [Int]
            sentKidIDs = Set(storedIDs ?? [])
        }
    }

    func markSent(kidID: Int) {
        guard let briefing,
              briefing.date == requestedDateString,
              briefing.kids.contains(where: { $0.id == kidID })
        else { return }

        sentKidIDs.insert(kidID)
        if !service.isMock {
            UserDefaults.standard.set(Array(sentKidIDs), forKey: sentKey(for: briefing.date))
        }
    }

    func isSent(kidID: Int) -> Bool {
        sentKidIDs.contains(kidID)
    }

    func prepareDailyBriefing(kidID: Int) async {
        guard let kid = briefing?.kids.first(where: { $0.id == kidID }),
              kid.briefing == nil
        else { return }
        await createDailyBriefing(kidID: kidID)
    }

    func refineSelectedBriefing() async {
        guard canRefine, let briefingID = selectedKid?.briefing?.id else { return }

        let submittedInstruction = instruction
        let submittedRevision = instructionRevision

        let isUpdated = await updateDailyBriefing(
            briefingID: briefingID,
            instruction: submittedInstruction
        )

        if isUpdated && instructionRevision == submittedRevision {
            instruction = ""
        }
    }

    @discardableResult
    func updateDailyBriefing(briefingID: Int, instruction: String) async -> Bool {
        guard generatingKidID == nil, refiningBriefingID == nil else { return false }
        guard !instruction.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return false }
        guard let requestedDateString,
              let briefing,
              briefing.date == requestedDateString,
              briefing.kids.contains(where: { $0.briefing?.id == briefingID })
        else { return false }

        refiningBriefingID = briefingID
        defer { refiningBriefingID = nil }

        guard let message = try? await service.updateDailyBriefing(
            briefingID: briefingID,
            instruction: instruction
        ) else { return false }
        guard message.id == briefingID,
              self.requestedDateString == requestedDateString,
              var briefing = self.briefing,
              briefing.date == requestedDateString,
              let index = briefing.kids.firstIndex(where: { $0.briefing?.id == briefingID })
        else { return false }
        latestFetchRequestID += 1
        briefing.kids[index].briefing = message
        self.briefing = briefing
        return true
    }

    func selectKid(kidID: Int) {
        guard briefing?.kids.contains(where: { $0.id == kidID }) == true else { return }
        setSelectedKidID(kidID)
    }

    func selectInitialKid() {
        setSelectedKidID(remainingKids.first?.id ?? briefing?.kids.first?.id)
        phase = briefing?.kids.isEmpty == false && remainingKids.isEmpty ? .allDone : .compose
    }

    func completeSending(kidID: Int) -> Bool {
        guard !isSent(kidID: kidID) else { return false }

        markSent(kidID: kidID)
        guard isSent(kidID: kidID) else { return false }

        lastSentKidID = kidID
        phase = remainingKids.isEmpty ? .allDone : .sent
        return true
    }

    func continueBriefing() {
        guard phase == .sent, let nextKid = remainingKids.first else { return }
        selectKid(kidID: nextKid.id)
        phase = .compose
    }

    private func setSelectedKidID(_ kidID: Int?) {
        guard selectedKidID != kidID else { return }
        selectedKidID = kidID
        instruction = ""
    }

    private func createDailyBriefing(kidID: Int) async {
        guard generatingKidID == nil, refiningBriefingID == nil else { return }
        guard let dateString = requestedDateString,
              briefing?.date == dateString,
              briefing?.kids.contains(where: { $0.id == kidID }) == true
        else { return }

        generatingKidID = kidID
        defer { generatingKidID = nil }

        guard let message = try? await service.createDailyBriefing(
            kidID: kidID,
            date: dateString
        ) else { return }
        guard requestedDateString == dateString,
              var briefing,
              briefing.date == dateString,
              let index = briefing.kids.firstIndex(where: { $0.id == kidID })
        else { return }
        latestFetchRequestID += 1
        briefing.kids[index].briefing = message
        self.briefing = briefing
    }

    private func sentKey(for date: String) -> String {
        "briefing.sent.\(date)"
    }
}
