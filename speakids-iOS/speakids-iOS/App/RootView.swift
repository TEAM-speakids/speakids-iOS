//
//  RootView.swift
//  speakids-iOS
//
//  Created by h2e on 11/21/26.
//

import SwiftUI

struct RootView: View {
    @Environment(AppRouter.self) private var router
    @Environment(AppDependency.self) private var dependency
    @Environment(ToastPresenter.self) private var toastPresenter
    @State private var sheetDragOffset: CGFloat = 0
    @State private var voiceInputViewModel: VoiceInputViewModel?
    @State private var briefingViewModel: BriefingViewModel?
    @State private var confirmedBriefingTarget: BriefingSendTargetModel?

    var body: some View {
        @Bindable var router = router

        NavigationStack(path: $router.path) {
            tabContentView
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaInset(edge: .bottom) {
                    if router.selectedTab != .briefing {
                        tabBarView
                    }
                }
                .navigationDestination(for: Route.self) { route in
                    destinationView(for: route)
                }
        }
        .overlay {
            sheetOverlayView
        }
        .overlay(alignment: .top) {
            toastOverlayView
        }
        .animation(
            .easeOut(duration: Metric.sheetAnimationDuration),
            value: router.presentedSheet
        )
        .animation(
            .easeOut(duration: Metric.toastAnimationDuration),
            value: toastPresenter.message
        )
        .onChange(of: router.selectedTab) { _, tab in
            guard tab != .briefing else { return }
            confirmedBriefingTarget = nil
            if case .briefingSendConfirm? = router.presentedSheet {
                router.dismissSheet()
            }
        }
        .task {
            if briefingViewModel == nil {
                briefingViewModel = BriefingViewModel(service: dependency.briefingService)
            }
            if AppPreviewConfiguration.isBriefingEnabled {
                router.selectTab(.briefing)
            }
            await prepareVoiceInput()
        }
    }

    private var sheetOverlayView: some View {
        ZStack(alignment: router.presentedSheet?.isCentered == true ? .center : .bottom) {
            if let sheet = router.presentedSheet {
                Color.baseBlack
                    .opacity(sheet.isCentered ? Metric.modalDimOpacity : Metric.sheetDimOpacity)
                    .ignoresSafeArea()
                    .transition(.opacity)

                if sheet.isCentered {
                    sheetView(for: sheet)
                        .transition(.opacity)
                        .zIndex(1)
                } else {
                    bottomSheetView(for: sheet)
                }
            }
        }
        .onChange(of: router.presentedSheet) { _, sheet in
            guard sheet != nil else { return }
            sheetDragOffset = 0
        }
    }

    @ViewBuilder
    private var toastOverlayView: some View {
        if let message = toastPresenter.message {
            ToastView(message: message)
                .padding(.top, Metric.toastTopPadding)
                .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    private func bottomSheetView(for sheet: AppSheet) -> some View {
        sheetView(for: sheet)
            .frame(maxWidth: .infinity)
            .background {
                UnevenRoundedRectangle(
                    topLeadingRadius: Metric.sheetCornerRadius,
                    topTrailingRadius: Metric.sheetCornerRadius
                )
                .fill(.baseWhite)
                .ignoresSafeArea(edges: .bottom)
            }
            .offset(y: sheetDragOffset)
            .gesture(sheetDragGesture)
            .transition(.move(edge: .bottom))
            .zIndex(1)
    }

    private var sheetDragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                sheetDragOffset = max(value.translation.height, 0)
            }
            .onEnded { value in
                guard value.translation.height > Metric.sheetDismissDistance else {
                    withAnimation(.easeOut(duration: Metric.sheetAnimationDuration)) {
                        sheetDragOffset = 0
                    }
                    return
                }
                router.dismissSheet()
            }
    }

    @ViewBuilder
    private var tabContentView: some View {
        switch router.selectedTab {
        case .home:
            HomeView(viewModel: HomeViewModel(service: dependency.homeService))
        case .briefing:
            if let briefingViewModel {
                BriefingView(
                    viewModel: briefingViewModel,
                    confirmedTarget: $confirmedBriefingTarget
                )
            }
        case .childList:
            ChildListView(viewModel: ChildListViewModel(service: dependency.childService))
        }
    }

    private var tabBarView: some View {
        HStack(spacing: Metric.tabItemSpacing) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                tabItemView(tab)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Metric.tabBarInnerPadding)
        .frame(height: Metric.tabBarHeight)
        .background(.baseWhite)
        .clipShape(Capsule())
        .shadow(
            color: .baseBlack.opacity(Metric.tabBarShadowOpacity),
            radius: Metric.tabBarShadowRadius
        )
        .padding(.horizontal, Metric.tabBarOuterPadding)
    }

    private func tabItemView(_ tab: AppTab) -> some View {
        Button {
            router.selectTab(tab)
        } label: {
            let isSelected = tab == router.selectedTab

            VStack(spacing: Metric.tabIconTitleSpacing) {
                Image(tab.icon(isSelected: isSelected))
                    .resizable()
                    .frame(width: tab.iconSize, height: tab.iconSize)

                Text(tab.title)
                    .typography(.caption3)
                    .foregroundStyle(isSelected ? .primary500 : .disabled150)
                    .lineLimit(1)
                    .fixedSize()
            }
            .frame(minWidth: Metric.tabItemSize, minHeight: Metric.tabItemSize)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func destinationView(for route: Route) -> some View {
        switch route {
        case .childRegister:
            ChildRegisterView(viewModel: ChildRegisterViewModel(service: dependency.childService))
        case .childDetail(let childID):
            ChildDetailView(
                viewModel: ChildDetailViewModel(
                    childID: childID,
                    service: dependency.childService
                )
            )
        case .recordInput:
            RecordInputView(
                viewModel: RecordInputViewModel(
                    childService: dependency.childService,
                    careRecordService: dependency.careRecordService
                )
            )
        }
    }

    @ViewBuilder
    private func sheetView(for sheet: AppSheet) -> some View {
        switch sheet {
        case .voiceInput(let teacherName):
            if let voiceInputViewModel {
                VoiceInputView(teacherName: teacherName, viewModel: voiceInputViewModel)
            }
        case .childDelete(let child):
            ChildListDeleteModalView(
                child: child,
                viewModel: ChildListDeleteViewModel(
                    childID: child.id,
                    service: dependency.childService
                )
            )
        case .briefingSendConfirm(let target):
            BriefingSendConfirmModalView(target: target) {
                guard router.selectedTab == .briefing,
                      router.presentedSheet == .briefingSendConfirm(target: target)
                else { return }
                router.dismissSheet()
                confirmedBriefingTarget = target
            }
        }
    }

    private func prepareVoiceInput() async {
        let viewModel = VoiceInputViewModel(
            service: dependency.voiceInputRecognitionService,
            careRecordService: dependency.careRecordService,
            childService: dependency.childService
        )
        voiceInputViewModel = viewModel
        await viewModel.fetchChildren()
    }
}

private extension RootView {
    enum Metric {
        static let tabBarHeight: CGFloat = 84
        static let tabBarInnerPadding: CGFloat = 35
        static let tabBarOuterPadding: CGFloat = 24
        static let tabItemSpacing: CGFloat = 50
        static let tabItemSize: CGFloat = 48
        static let tabIconTitleSpacing: CGFloat = 3
        static let tabBarShadowOpacity: Double = 0.1
        static let tabBarShadowRadius: CGFloat = 4
        static let sheetCornerRadius: CGFloat = 30
        static let sheetDimOpacity: Double = 0.56
        static let modalDimOpacity: Double = 0.65
        static let sheetDismissDistance: CGFloat = 100
        static let sheetAnimationDuration: Double = 0.25
        static let toastTopPadding: CGFloat = 8
        static let toastAnimationDuration: Double = 0.25
    }
}
