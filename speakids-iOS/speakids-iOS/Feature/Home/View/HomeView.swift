//
//  HomeView.swift
//  speakids-iOS
//
//  Created by h2e on 11/21/26.
//

import SwiftUI

struct HomeView: View {
    @Environment(AppRouter.self) private var router
    @Environment(WatchSyncReceiver.self) private var watchSyncReceiver
    @State private var viewModel: HomeViewModel

    private var children: [HomeChildModel] {
        viewModel.home?.unrecordedChildren ?? []
    }

    private var records: [HomeRecordModel] {
        viewModel.home?.records ?? []
    }

    private var greetingText: String {
        let greeting = "반갑습니다"
        let name = viewModel.home?.teacherName.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !name.isEmpty else { return greeting }
        return "\(name) \(greeting)"
    }

    init(viewModel: HomeViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                headerView

                childrenView
                    .padding(.top, Metric.childrenTopPadding)

                memoSectionView
                    .padding(.top, Metric.memoSectionTopPadding)

                recordSectionView
                    .padding(.top, Metric.recordSectionTopPadding)

                shortcutSectionView
                    .padding(.top, Metric.shortcutSectionTopPadding)
            }
            .padding(.horizontal, Metric.horizontalPadding)
            .padding(.vertical, Metric.verticalPadding)
        }
        .background { backgroundView }
        .task(id: watchSyncReceiver.careRecordSavedCount) {
            await viewModel.fetchHome()
        }
    }

    private var backgroundView: some View {
        VStack(spacing: 0) {
            Color.baseWhite
                .frame(height: Metric.gradientTopOffset)

            LinearGradient(
                colors: [.baseWhite, .baseGradient],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }

    private var headerView: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(.iconManageOn)
                .resizable()
                .frame(width: Metric.logoSize, height: Metric.logoSize)
                .offset(x: Metric.logoOffsetX)
                .padding(.top, Metric.logoTopPadding)

            Text(viewModel.todayText)
                .typography(.caption1)
                .foregroundStyle(.textBlack)
                .padding(.top, Metric.dateTopPadding)

            Text(greetingText)
                .typography(.header1)
                .foregroundStyle(.textBlack)
                .skeleton(!viewModel.hasFetched)
                .padding(.top, Metric.greetingTopPadding)
        }
    }

    private var childrenView: some View {
        VStack(alignment: .leading, spacing: Metric.childrenSpacing) {
            HStack {
                Text("아직은 아이들에 대한 돌봄 기록이 없어요!")
                    .typography(.caption1)
                    .foregroundStyle(.textBlack)

                Spacer()

                Button {
                    Task { await viewModel.fetchHome() }
                } label: {
                    Image(.iconRefresh)
                        .resizable()
                        .frame(width: Metric.refreshIconSize, height: Metric.refreshIconSize)
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Metric.cardSpacing) {
                    if viewModel.hasFetched {
                        ForEach(children) { child in
                            ProfileCard(childID: child.id, name: child.name, size: .large)
                        }
                    } else {
                        ForEach(0..<Metric.skeletonChildCount, id: \.self) { _ in
                            SkeletonBox(
                                width: ProfileCardSize.large.length,
                                height: ProfileCardSize.large.length,
                                cornerRadius: ProfileCardSize.large.cornerRadius
                            )
                        }
                    }
                }
            }
        }
    }

    private var memoSectionView: some View {
        VStack(alignment: .leading, spacing: Metric.sectionTitleSpacing) {
            sectionTitleView("돌봄 기록 작성하기")

            HStack(spacing: Metric.cardSpacing) {
                HomeMemoCardView(kind: .text) {
                    router.push(.recordInput)
                }

                HomeMemoCardView(kind: .voice) {
                    router.presentSheet(.voiceInput(teacherName: viewModel.home?.teacherName ?? ""))
                }
            }
        }
    }

    private var recordSectionView: some View {
        VStack(alignment: .leading, spacing: Metric.sectionTitleSpacing) {
            sectionTitleView("오늘의 기록")

            ScrollView(showsIndicators: false) {
                VStack(spacing: Metric.recordSpacing) {
                    if viewModel.hasFetched {
                        ForEach(records) { record in
                            recordRowView(record)
                        }
                    } else {
                        ForEach(0..<Metric.skeletonRecordCount, id: \.self) { _ in
                            recordSkeletonRowView
                        }
                    }
                }
                .padding(.horizontal, Metric.recordHorizontalPadding)
                .padding(.vertical, Metric.recordVerticalPadding)
            }
            .frame(maxWidth: .infinity)
            .frame(height: Metric.recordBoxHeight)
            .background(.baseWhite)
            .clipShape(RoundedRectangle(cornerRadius: Metric.cardCornerRadius))
            .shadow(
                color: .baseBlack.opacity(Metric.recordShadowOpacity),
                radius: Metric.recordShadowRadius
            )
        }
    }

    private var recordSkeletonRowView: some View {
        HStack(spacing: Metric.skeletonRowSpacing) {
            SkeletonBox(
                width: ProfileCardSize.small.length,
                height: ProfileCardSize.small.length,
                cornerRadius: ProfileCardSize.small.cornerRadius
            )

            VStack(alignment: .leading, spacing: Metric.skeletonLineSpacing) {
                SkeletonBox(width: Metric.skeletonNameWidth, height: Metric.skeletonLineHeight)

                SkeletonBox(width: Metric.skeletonTimeWidth, height: Metric.skeletonLineHeight)
            }

            Spacer()

            SkeletonBox(width: Metric.skeletonLabelWidth, height: Metric.skeletonLabelHeight)
        }
    }

    private var shortcutSectionView: some View {
        VStack(alignment: .leading, spacing: Metric.shortcutTitleSpacing) {
            sectionTitleView("바로가기")

            HStack {
                Text("오늘 하루 브리핑 작성하기")
                    .typography(.body1)
                    .foregroundStyle(.textBlack)

                Spacer()

                Button {
                    router.selectTab(.briefing)
                } label: {
                    Text("바로가기")
                        .typography(.body2)
                        .foregroundStyle(.primary600)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, Metric.shortcutHorizontalPadding)
            .frame(height: Metric.shortcutHeight)
            .background(.baseWhite)
            .clipShape(RoundedRectangle(cornerRadius: Metric.cardCornerRadius))
        }
    }

    private func sectionTitleView(_ title: String) -> some View {
        Text(title)
            .typography(.subHeader1)
            .foregroundStyle(.textBlack)
    }
    
    private func recordRowView(_ record: HomeRecordModel) -> some View {
        HStack(spacing: Metric.recordRowSpacing) {
            ProfileCard(childID: record.colorID, name: record.childName, size: .small)

            VStack(alignment: .leading, spacing: 0) {
                Text(record.childName)
                    .typography(.caption2)
                    .frame(height: Metric.recordNameHeight)

                Text(viewModel.timeText(for: record.recordedAt))
                    .typography(.body5)
                    .frame(height: Metric.recordTimeHeight)
            }
            .foregroundStyle(.textBlack)

            Spacer()

            labelCheckView(record.category)
        }
        .frame(height: Metric.recordRowHeight)
    }
    
    private func labelCheckView(_ category: CareRecordCategoryModel) -> some View {
        HStack(spacing: Metric.labelSpacing) {
            Text(category.title)
                .typography(.caption2)
                .foregroundStyle(.baseWhite)

            Image(.iconLabelCheck)
                .resizable()
                .frame(width: Metric.labelIconSize, height: Metric.labelIconSize)
        }
        .padding(.horizontal, Metric.labelHorizontalPadding)
        .frame(height: Metric.labelHeight)
        .background(.pointMint100)
        .clipShape(Capsule())
    }
}

private extension HomeView {
    enum Metric {
        static let horizontalPadding: CGFloat = 24
        static let verticalPadding: CGFloat = 18
        static let gradientTopOffset: CGFloat = 281
        static let logoSize: CGFloat = 30
        static let logoOffsetX: CGFloat = -4
        static let logoTopPadding: CGFloat = 2
        static let dateTopPadding: CGFloat = 3
        static let greetingTopPadding: CGFloat = 5
        static let childrenTopPadding: CGFloat = 22
        static let childrenSpacing: CGFloat = 8
        static let refreshIconSize: CGFloat = 24
        static let cardSpacing: CGFloat = 13
        static let memoSectionTopPadding: CGFloat = 37
        static let recordSectionTopPadding: CGFloat = 29
        static let shortcutSectionTopPadding: CGFloat = 25
        static let sectionTitleSpacing: CGFloat = 12
        static let shortcutTitleSpacing: CGFloat = 14
        static let cardCornerRadius: CGFloat = 15
        static let recordBoxHeight: CGFloat = 188
        static let recordSpacing: CGFloat = 18
        static let recordHorizontalPadding: CGFloat = 16
        static let recordVerticalPadding: CGFloat = 13
        static let recordShadowOpacity: Double = 0.05
        static let recordShadowRadius: CGFloat = 7.5
        static let shortcutHorizontalPadding: CGFloat = 15
        static let shortcutHeight: CGFloat = 70
        static let skeletonChildCount = 4
        static let skeletonRecordCount = 3
        static let skeletonRowSpacing: CGFloat = 8
        static let skeletonLineSpacing: CGFloat = 6
        static let skeletonLineHeight: CGFloat = 14
        static let skeletonNameWidth: CGFloat = 56
        static let skeletonTimeWidth: CGFloat = 84
        static let skeletonLabelWidth: CGFloat = 64
        static let skeletonLabelHeight: CGFloat = 26
        static let recordRowHeight: CGFloat = 42
        static let recordRowSpacing: CGFloat = 8
        static let recordNameHeight: CGFloat = 23
        static let recordTimeHeight: CGFloat = 18
        static let labelHeight: CGFloat = 42
        static let labelHorizontalPadding: CGFloat = 8
        static let labelSpacing: CGFloat = 3
        static let labelIconSize: CGFloat = 27
    }
}
