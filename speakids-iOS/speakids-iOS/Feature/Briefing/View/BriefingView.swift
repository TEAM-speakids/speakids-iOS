//
//  BriefingView.swift
//  speakids-iOS
//
//  Created by Seoyoung Lee on 11/21/26.
//

import SwiftUI

struct BriefingView: View {
    @Environment(AppRouter.self) private var router
    @Binding private var confirmedTarget: BriefingSendTargetModel?
    private let viewModel: BriefingViewModel
    @State private var hasInitialized = false
    @State private var messageDraft: BriefingMessageDraftModel?
    @State private var isMessagePresented = false
    @State private var isFirstTextVisible = true
    @State private var isSecondTextVisible = false
    @State private var isStampVisible = false

    private var canComposeMessage: Bool {
        hasInitialized
            && viewModel.sendTarget != nil
            && !isMessagePresented
            && messageDraft == nil
            && (viewModel.isMockPreview || BriefingMessageComposeView.canSendText)
    }

    init(
        viewModel: BriefingViewModel,
        confirmedTarget: Binding<BriefingSendTargetModel?>
    ) {
        self.viewModel = viewModel
        _confirmedTarget = confirmedTarget
    }

    var body: some View {
        Group {
            switch hasInitialized ? viewModel.phase : .compose {
            case .compose: composeView
            case .sent: sentView
            case .allDone: allDoneView
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .background(.baseWhite)
        .task {
            await viewModel.fetchAndSelectInitialKid()
            guard !Task.isCancelled else { return }
            hasInitialized = true
        }
        .sheet(isPresented: $isMessagePresented, onDismiss: { messageDraft = nil }) {
            if let draft = messageDraft {
                BriefingMessageComposeView(
                    isPresented: $isMessagePresented,
                    recipient: draft.recipient,
                    content: draft.content,
                    onFinish: { result in
                        handleMessageResult(result, target: draft.target)
                    }
                )
            }
        }
        .onChange(of: confirmedTarget) { _, target in
            guard let target else { return }
            confirmedTarget = nil
            beginMessage(for: target)
        }
    }

    private var composeView: some View {
        VStack(spacing: 0) {
            headerView

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    introductionView
                    profileSelectionView
                    Rectangle()
                        .fill(.gray50)
                        .frame(height: Metric.sectionDividerHeight)
                    childDetailsView
                        .background(alignment: .top) {
                            childDetailsBackgroundView
                        }
                }
            }
            .scrollDismissesKeyboard(.interactively)

            BriefingBottomButtonView(title: "문자 발송하기", isEnabled: canComposeMessage) {
                guard let target = viewModel.sendTarget else { return }
                router.presentSheet(.briefingSendConfirm(target: target))
            }
        }
        .task(id: hasInitialized ? viewModel.preparationKey : nil) {
            guard hasInitialized else { return }
            await viewModel.prepareSelectedDailyBriefing()
        }
    }

    private var childDetailsBackgroundView: some View {
        LinearGradient(
            stops: [
                .init(color: .baseWhite.opacity(0), location: 0),
                .init(color: .baseWhite.opacity(0), location: Metric.gradientStartLocation),
                .init(color: .baseGradient, location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .opacity(Metric.gradientOpacity)
        .frame(height: Metric.gradientHeight)
        .offset(y: -Metric.gradientTopOverlap)
    }

    private var headerView: some View {
        NavigationHeader(title: "브리핑 작성", style: .bar) {
            router.selectTab(.home)
        }
    }

    private var introductionView: some View {
        VStack(alignment: .leading, spacing: Metric.introductionSpacing) {
            Text(hasInitialized ? viewModel.briefingDateText : "")
                .typography(.caption1)
            Text("돌봄 기록을 마무리해요")
                .typography(.header2)
            (Text("기록한 아이 ").font(Typography.caption1.font)
                + Text("\(viewModel.briefing?.recordedKidNames.count ?? 0)명")
                    .font(Typography.body2.font))
                .skeleton(!hasInitialized)
        }
        .foregroundStyle(.textBlack)
        .padding(.horizontal, Metric.horizontalPadding)
        .padding(.top, Metric.introductionTopPadding)
        .padding(.bottom, Metric.introductionBottomPadding)
    }

    private var profileSelectionView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Metric.profileSpacing) {
                if hasInitialized {
                    ForEach(viewModel.briefing?.kids ?? []) { kid in
                        Button {
                            viewModel.selectKid(kidID: kid.id)
                        } label: {
                            BriefingCompletedProfileView(
                                kid: kid,
                                size: .medium,
                                isCompleted: viewModel.isSent(kidID: kid.id)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    ForEach(0..<Metric.skeletonProfileCount, id: \.self) { _ in
                        SkeletonBox(
                            width: ProfileCardSize.medium.length,
                            height: ProfileCardSize.medium.length,
                            cornerRadius: ProfileCardSize.medium.cornerRadius
                        )
                    }
                }
            }
            .padding(.horizontal, Metric.profileHorizontalPadding)
        }
        .padding(.bottom, Metric.profileBottomPadding)
    }

    @ViewBuilder
    private var childDetailsView: some View {
        if hasInitialized, let kid = viewModel.selectedKid {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: Metric.detailsProfileSpacing) {
                    BriefingCompletedProfileView(
                        kid: kid,
                        size: .large,
                        isCompleted: viewModel.isSent(kidID: kid.id)
                    )

                    VStack(alignment: .leading, spacing: Metric.detailsTextSpacing) {
                        (Text(kid.name).font(Typography.body4.font)
                            + Text(" 만\(kid.age)세").font(Typography.body5.font))
                        Text("오늘 기록 \(kid.recordCount)건 완료")
                            .typography(.body5)
                    }
                    .foregroundStyle(.textBlack)
                }
                .padding(.bottom, Metric.detailsProfileBottomPadding)

                summaryView(kid)
                    .padding(.bottom, Metric.summaryBottomPadding)

                refinementView(kid)
            }
            .padding(.horizontal, Metric.horizontalPadding)
            .padding(.top, Metric.detailsTopPadding)
            .padding(.bottom, Metric.detailsBottomPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else if !hasInitialized {
            childDetailsSkeletonView
        }
    }

    private var childDetailsSkeletonView: some View {
        VStack(alignment: .leading, spacing: Metric.skeletonSectionSpacing) {
            HStack(spacing: Metric.detailsProfileSpacing) {
                SkeletonBox(
                    width: ProfileCardSize.large.length,
                    height: ProfileCardSize.large.length,
                    cornerRadius: ProfileCardSize.large.cornerRadius
                )

                VStack(alignment: .leading, spacing: Metric.skeletonLineSpacing) {
                    SkeletonBox(width: Metric.skeletonNameWidth, height: Metric.skeletonLineHeight)

                    SkeletonBox(width: Metric.skeletonCountWidth, height: Metric.skeletonLineHeight)
                }
            }

            VStack(alignment: .leading, spacing: Metric.skeletonLineSpacing) {
                ForEach(0..<Metric.skeletonSummaryCount, id: \.self) { _ in
                    SkeletonBox(height: Metric.skeletonSummaryHeight)
                }
            }
        }
        .padding(.horizontal, Metric.horizontalPadding)
        .padding(.top, Metric.detailsTopPadding)
        .padding(.bottom, Metric.detailsBottomPadding)
    }

    private func summaryView(_ kid: BriefingKidModel) -> some View {
        let rows = kid.summaryRows

        return VStack(alignment: .leading, spacing: Metric.summarySpacing) {
            ForEach(rows.indices, id: \.self) { index in
                HStack(spacing: Metric.summarySpacing) {
                    ForEach(rows[index], id: \.category) { item in
                        CategorySummaryChip(category: item.category, summary: "\(item.count)회")
                    }
                }
            }
        }
    }

    private func refinementView(_ kid: BriefingKidModel) -> some View {
        VStack(alignment: .leading, spacing: Metric.refinementTitleSpacing) {
            Text("내용 다듬기")
                .typography(.subHeader1)
                .foregroundStyle(.textBlack)

            if let message = kid.briefing {
                VStack(alignment: .leading, spacing: Metric.refinementContentSpacing) {
                    Text(kid.briefingContent ?? message.content)
                        .typography(.body5)
                        .foregroundStyle(.textBlack)

                    refinementInputView
                }
                .padding(Metric.refinementCardPadding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.baseWhite)
                .clipShape(RoundedRectangle(cornerRadius: Metric.refinementCardCornerRadius))
                .overlay {
                    RoundedRectangle(cornerRadius: Metric.refinementCardCornerRadius)
                        .stroke(.gray300, lineWidth: Metric.refinementBorderWidth)
                }
            }
        }
    }

    private var refinementInputView: some View {
        @Bindable var viewModel = viewModel

        return HStack(spacing: Metric.refinementInputSpacing) {
            TextField(
                "수정하고 싶은 방향을 알려주세요",
                text: $viewModel.instruction
            )
            .font(Typography.body5.font)
            .submitLabel(.done)

            Button("수정") {
                Task {
                    await viewModel.refineSelectedBriefing()
                }
            }
            .typography(.body4)
            .foregroundStyle(.baseWhite)
            .padding(.horizontal, Metric.refinementButtonHorizontalPadding)
            .frame(height: Metric.refinementButtonHeight)
            .background(.primary400)
            .clipShape(RoundedRectangle(cornerRadius: Metric.refinementInputCornerRadius))
            .disabled(!viewModel.canRefine)
        }
        .padding(Metric.refinementInputPadding)
        .background(.gray50)
        .clipShape(RoundedRectangle(cornerRadius: Metric.refinementInputCornerRadius))
    }

    private var sentView: some View {
        VStack {
            Spacer()

            if let lastSentKid = viewModel.lastSentKid {
                sentProfilesView(lastSentKid)
                sentMessageView(lastSentKid)
                    .padding(.top, Metric.completionMessageTopPadding)
            }

            Spacer()

            BriefingBottomButtonView(title: "이어서 작성", isEnabled: isSecondTextVisible) {
                viewModel.continueBriefing()
            }
        }
    }

    private func sentProfilesView(_ kid: BriefingKidModel) -> some View {
        HStack(spacing: Metric.sentProfileSpacing) {
            BriefingCompletedProfileView(
                kid: kid,
                size: .extraLarge,
                isCompleted: isStampVisible,
                stampScale: isStampVisible ? 1 : Metric.initialStampScale
            )

            ForEach(viewModel.remainingKids.prefix(Metric.remainingProfileLimit)) { kid in
                ProfileCard(childID: kid.id, name: kid.name, size: .medium)
            }
        }
    }

    private func sentMessageView(_ kid: BriefingKidModel) -> some View {
        VStack(spacing: Metric.sentMessageSpacing) {
            if isFirstTextVisible {
                Text("\(kid.name.dropFirst())이의 부모님에게")
                    .typography(.header2)
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }

            VStack(spacing: Metric.sentMessageLineSpacing) {
                Text("전송을 완료했어요")
                    .typography(.header2)
                    .foregroundStyle(.primary400)
                Text("이어서 브리핑을 작성해볼까요?")
                    .typography(.header3)
            }
            .offset(y: isSecondTextVisible ? 0 : Metric.sentMessageInitialOffset)
            .opacity(isSecondTextVisible ? 1 : 0)
        }
        .foregroundStyle(.textBlack)
    }

    private var allDoneView: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                Spacer()

                carouselView
                    .frame(height: Metric.carouselProfileSize)

                Text("오늘의 브리핑 완료!")
                    .typography(.header2)
                    .foregroundStyle(.primary400)
                    .padding(.top, Metric.completionMessageTopPadding)
                Text("아이들과 함께하느라 수고 많으셨어요")
                    .typography(.header3)
                    .foregroundStyle(.textBlack)
                    .padding(.top, Metric.sentMessageSpacing)

                Spacer()

                BriefingBottomButtonView(title: "홈 으로", isEnabled: true) {
                    router.selectTab(.home)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }

    private var carouselView: some View {
        GeometryReader { geometry in
            TimelineView(.periodic(from: .now, by: Metric.carouselInterval)) { timeline in
                let kids = viewModel.briefing?.kids ?? []
                let itemWidth = Metric.carouselProfileSize + Metric.carouselSpacing
                let cycleWidth = CGFloat(kids.count) * itemWidth
                let elapsed = timeline.date.timeIntervalSinceReferenceDate
                let offset = cycleWidth > 0
                    ? CGFloat(elapsed * Metric.carouselSpeed).truncatingRemainder(dividingBy: cycleWidth)
                    : 0

                HStack(spacing: Metric.carouselSpacing) {
                    ForEach(0..<Metric.carouselRepetitions, id: \.self) { repetition in
                        ForEach(kids) { kid in
                            BriefingCompletedProfileView(
                                kid: kid,
                                size: .extraLarge,
                                isCompleted: viewModel.isSent(kidID: kid.id)
                            )
                            .scaleEffect(Metric.carouselProfileSize / ProfileCardSize.extraLarge.length)
                            .frame(
                                width: Metric.carouselProfileSize,
                                height: Metric.carouselProfileSize
                            )
                            .id("\(repetition)-\(kid.id)")
                        }
                    }
                }
                .offset(x: -cycleWidth - offset)
                .frame(width: geometry.size.width, alignment: .leading)
                .clipped()
            }
        }
    }

    private func beginMessage(for target: BriefingSendTargetModel) {
        guard router.selectedTab == .briefing,
              canComposeMessage,
              let draft = viewModel.messageDraft(for: target)
        else { return }

        if viewModel.isMockPreview {
            handleMessageResult(.sent, target: draft.target)
        } else {
            messageDraft = draft
            isMessagePresented = true
        }
    }

    private func handleMessageResult(
        _ result: BriefingMessageComposeResult,
        target: BriefingSendTargetModel
    ) {
        guard case .sent = result,
              viewModel.completeSending(target: target),
              viewModel.phase == .sent
        else { return }

        isFirstTextVisible = true
        isSecondTextVisible = false
        isStampVisible = false

        Task {
            try? await Task.sleep(for: Metric.firstMessageDelay)
            withAnimation(.easeInOut(duration: Metric.firstMessageAnimationDuration)) {
                isFirstTextVisible = false
            }
            try? await Task.sleep(for: Metric.stampDelay)
            withAnimation(
                .spring(response: Metric.stampSpringResponse, dampingFraction: Metric.stampDamping)
            ) {
                isSecondTextVisible = true
                isStampVisible = true
            }
        }
    }
}

private enum Metric {
    static let horizontalPadding: CGFloat = 24
    static let sectionDividerHeight: CGFloat = 2

    static let introductionSpacing: CGFloat = 5
    static let introductionTopPadding: CGFloat = 24
    static let introductionBottomPadding: CGFloat = 18
    static let profileSpacing: CGFloat = 8
    static let profileHorizontalPadding: CGFloat = 21
    static let profileBottomPadding: CGFloat = 20

    static let gradientStartLocation: CGFloat = 0.2
    static let gradientOpacity: Double = 0.8
    static let gradientHeight: CGFloat = 722
    static let gradientTopOverlap: CGFloat = 31

    static let detailsProfileSpacing: CGFloat = 20
    static let detailsTextSpacing: CGFloat = 3
    static let detailsProfileBottomPadding: CGFloat = 29
    static let detailsTopPadding: CGFloat = 25
    static let detailsBottomPadding: CGFloat = 30
    static let summarySpacing: CGFloat = 10
    static let summaryBottomPadding: CGFloat = 38

    static let refinementTitleSpacing: CGFloat = 10
    static let refinementContentSpacing: CGFloat = 20
    static let refinementInputSpacing: CGFloat = 8
    static let refinementInputPadding: CGFloat = 7
    static let refinementButtonHorizontalPadding: CGFloat = 12
    static let refinementButtonHeight: CGFloat = 31
    static let refinementInputCornerRadius: CGFloat = 10
    static let refinementCardPadding: CGFloat = 15
    static let refinementCardCornerRadius: CGFloat = 15
    static let refinementBorderWidth: CGFloat = 1

    static let sentProfileSpacing: CGFloat = 9
    static let initialStampScale: CGFloat = 0.1
    static let remainingProfileLimit = 3
    static let sentMessageSpacing: CGFloat = 4
    static let sentMessageLineSpacing: CGFloat = 3
    static let sentMessageInitialOffset: CGFloat = 50
    static let completionMessageTopPadding: CGFloat = 48
    static let firstMessageDelay: Duration = .milliseconds(350)
    static let firstMessageAnimationDuration: Double = 0.35
    static let stampDelay: Duration = .milliseconds(300)
    static let stampSpringResponse: Double = 0.5
    static let stampDamping: Double = 0.6

    static let carouselProfileSize: CGFloat = 85
    static let carouselSpacing: CGFloat = 14
    static let carouselInterval: TimeInterval = 1.0 / 30.0
    static let carouselSpeed: Double = 30
    static let carouselRepetitions = 7

    static let skeletonProfileCount = 4
    static let skeletonSectionSpacing: CGFloat = 29
    static let skeletonLineSpacing: CGFloat = 10
    static let skeletonLineHeight: CGFloat = 16
    static let skeletonNameWidth: CGFloat = 96
    static let skeletonCountWidth: CGFloat = 132
    static let skeletonSummaryCount = 3
    static let skeletonSummaryHeight: CGFloat = 36
}
