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

    var sendTarget: BriefingSendTargetModel? {
        guard hasFreshBriefingForSending,
              phase == .compose,
              let date = briefing?.date,
              let kid = selectedKid,
              let message = kid.briefing,
              kid.parent != nil,
              !isSent(kidID: kid.id),
              refiningBriefingID != message.id
        else { return nil }

        return BriefingSendTargetModel(
            date: date,
            kidID: kid.id,
            kidName: kid.name,
            briefingID: message.id
        )
    }

    var preparationKey: BriefingPreparationKeyModel? {
        guard let date = briefing?.date, let selectedKidID else { return nil }
        return BriefingPreparationKeyModel(date: date, kidID: selectedKidID)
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

    private var hasFreshBriefingForSending = false
    private var requestedDateString: String?
    private var latestFetchRequestID = 0
    private var mutationRevision = 0
    private var instructionRevision = 0
    @ObservationIgnored private var activeMutation: Task<Bool, Never>?
    @ObservationIgnored private var activeCreationKey: BriefingPreparationKeyModel?

    private let service: any BriefingServiceProtocol

    init(service: any BriefingServiceProtocol) {
        self.service = service
    }

    func fetchAndSelectInitialKid() async {
        guard !Task.isCancelled else { return }
        hasFreshBriefingForSending = false
        _ = await activeMutation?.value

        guard await fetchDailyBriefings(), !Task.isCancelled else { return }
        instruction = ""
        selectInitialKid()
    }

    @discardableResult
    func fetchDailyBriefings() async -> Bool {
        guard !Task.isCancelled else { return false }

        hasFreshBriefingForSending = false
        latestFetchRequestID += 1
        let requestID = latestFetchRequestID
        let fetchedRevision = mutationRevision
        defer {
            if latestFetchRequestID == requestID && !Task.isCancelled {
                hasFetched = true
            }
        }

        guard let briefing = try? await service.fetchDailyBriefings(),
              !Task.isCancelled,
              latestFetchRequestID == requestID,
              mutationRevision == fetchedRevision || briefing.date != requestedDateString
        else { return false }

        let isNewDate = requestedDateString != briefing.date
        if isNewDate {
            instruction = ""
            lastSentKidID = nil
        }
        self.briefing = briefing
        requestedDateString = briefing.date
        if service.isMock {
            if isNewDate { sentKidIDs = [] }
        } else {
            let storedIDs = UserDefaults.standard.array(forKey: sentKey(for: briefing.date)) as? [Int]
            sentKidIDs = Set(storedIDs ?? [])
        }
        hasFreshBriefingForSending = true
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

    func prepareSelectedDailyBriefing() async {
        guard let key = preparationKey, selectedKid?.briefing == nil else { return }

        while let mutation = activeMutation {
            guard !Task.isCancelled, phase == .compose, preparationKey == key else { return }
            let isGeneratingSelectedKid = activeCreationKey == key
            _ = await mutation.value
            if isGeneratingSelectedKid { return }
        }

        guard !Task.isCancelled, phase == .compose, preparationKey == key else { return }
        await prepareDailyBriefing(kidID: key.kidID)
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
        guard !Task.isCancelled, activeMutation == nil else { return false }
        guard !instruction.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return false }
        guard let requestedDateString,
              let briefing,
              briefing.date == requestedDateString,
              briefing.kids.contains(where: { $0.briefing?.id == briefingID })
        else { return false }

        refiningBriefingID = briefingID
        let mutation = Task {
            defer {
                refiningBriefingID = nil
                activeMutation = nil
            }
            return await performUpdate(
                briefingID: briefingID,
                instruction: instruction,
                date: requestedDateString
            )
        }
        activeMutation = mutation
        return await mutation.value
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

    func messageDraft(for target: BriefingSendTargetModel) -> BriefingMessageDraftModel? {
        guard sendTarget == target,
              let kid = selectedKid,
              let parent = kid.parent,
              let message = kid.briefing
        else { return nil }

        return BriefingMessageDraftModel(
            target: target,
            recipient: parent.phone,
            content: kid.briefingContent ?? message.content
        )
    }

    func handleMessageResult(
        _ result: BriefingMessageResultModel,
        target: BriefingSendTargetModel
    ) -> Bool {
        guard case .sent = result, briefing?.date == target.date else { return false }
        return completeSending(kidID: target.kidID)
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
        guard !Task.isCancelled, activeMutation == nil else { return }
        guard let dateString = requestedDateString,
              briefing?.date == dateString,
              briefing?.kids.contains(where: { $0.id == kidID }) == true
        else { return }

        generatingKidID = kidID
        activeCreationKey = BriefingPreparationKeyModel(date: dateString, kidID: kidID)
        let mutation = Task {
            defer {
                generatingKidID = nil
                activeCreationKey = nil
                activeMutation = nil
            }
            return await performCreation(kidID: kidID, date: dateString)
        }
        activeMutation = mutation
        _ = await mutation.value
    }

    private func performCreation(kidID: Int, date: String) async -> Bool {
        guard let message = try? await service.createDailyBriefing(kidID: kidID, date: date),
              !Task.isCancelled,
              requestedDateString == date,
              var briefing,
              briefing.date == date,
              let index = briefing.kids.firstIndex(where: { $0.id == kidID })
        else { return false }

        mutationRevision += 1
        briefing.kids[index].briefing = message
        self.briefing = briefing
        return true
    }

    private func performUpdate(
        briefingID: Int,
        instruction: String,
        date: String
    ) async -> Bool {
        guard let message = try? await service.updateDailyBriefing(
            briefingID: briefingID,
            instruction: instruction
        ),
              !Task.isCancelled,
              message.id == briefingID,
              requestedDateString == date,
              var briefing,
              briefing.date == date,
              let index = briefing.kids.firstIndex(where: { $0.briefing?.id == briefingID })
        else { return false }

        mutationRevision += 1
        briefing.kids[index].briefing = message
        self.briefing = briefing
        return true
    }

    private func sentKey(for date: String) -> String {
        "briefing.sent.\(date)"
    }
}
