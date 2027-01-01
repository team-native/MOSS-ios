import SwiftUI

enum MerchantTab: String, CaseIterable, Identifiable {
    case home = "홈"
    case reviews = "리뷰"
    case store = "매장"
    case more = "더보기"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .home: "house"
        case .reviews: "text.bubble"
        case .store: "storefront"
        case .more: "line.3.horizontal"
        }
    }
}

struct MerchantWorkspaceView: View {
    let onExit: () -> Void
    @StateObject private var viewModel = MerchantViewModel()
    @State private var selectedTab: MerchantTab = .home
    @State private var selectedReview: MerchantReviewRecord?
    @State private var selectedReplyEdit: MerchantReviewRecord?
    @State private var selectedStoreDestination: MerchantStoreDestination?
    @State private var operationInfoDraft = MerchantOperationInfoDraft.sample
    @State private var storeInfoDraft = MerchantStoreInfoDraft()
    @State private var storePolicyDraft = MerchantStorePolicyDraft()
    @State private var replyDrafts: [String: String] = [:]
    @State private var isShowingReviewReport = false
    @State private var submittedReport: MerchantReportSubmission?
    @State private var isShowingReportStatus = false
    @State private var isShowingBusinessVerification = false
    @State private var isShowingVerificationPending = false
    @State private var submittedVerification: MerchantBusinessVerificationSubmission?
    @State private var isShowingEventManagement = false
    @State private var isShowingEventCreate = false
    @State private var merchantEvents = MerchantEventRecord.sample
    @State private var merchantEventWeeklyCount = 1
    @State private var merchantEventFilter: MerchantEventFilter = .ongoing
    @State private var selectedMerchantEvent: MerchantEventRecord?
    @State private var isShowingNotifications = false

    var body: some View {
        Group {
            if isShowingNotifications {
                MerchantNotificationListView(
                    onBack: {
                        withAnimation(.snappy(duration: 0.25)) { isShowingNotifications = false }
                    },
                    onSelect: openNotificationTarget,
                    onReadStateChanged: { Task { await viewModel.loadNotifications() } }
                )
            } else if isShowingEventCreate {
                MerchantEventCreateView(
                    onBack: {
                        withAnimation(.snappy(duration: 0.25)) { isShowingEventCreate = false }
                    },
                    onSubmit: { event in
                        Task {
                            guard await viewModel.createEvent(event) else { return }
                            withAnimation(.snappy(duration: 0.3)) {
                                merchantEventWeeklyCount += 1
                                merchantEventFilter = .pending
                                isShowingEventCreate = false
                            }
                        }
                    }
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if let selectedMerchantEvent {
                MerchantEventEditView(
                    event: selectedMerchantEvent,
                    onBack: {
                        withAnimation(.snappy(duration: 0.25)) { self.selectedMerchantEvent = nil }
                    },
                    onSave: { event in
                        Task {
                            guard await viewModel.updateEvent(event) else { return }
                            withAnimation(.snappy(duration: 0.3)) {
                                // 수정한 이벤트는 다시 운영 정책 검토를 거친다
                                merchantEventFilter = .pending
                                self.selectedMerchantEvent = nil
                            }
                        }
                    },
                    onDelete: {
                        Task {
                            guard await viewModel.deleteEvent(eventId: selectedMerchantEvent.id) else { return }
                            withAnimation(.snappy(duration: 0.3)) {
                                self.selectedMerchantEvent = nil
                            }
                        }
                    }
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if isShowingEventManagement {
                MerchantEventManagementView(
                    events: $merchantEvents,
                    weeklyEventCount: $merchantEventWeeklyCount,
                    selectedFilter: $merchantEventFilter,
                    onBack: {
                        withAnimation(.snappy(duration: 0.25)) { isShowingEventManagement = false }
                    },
                    onCreate: {
                        withAnimation(.snappy(duration: 0.25)) { isShowingEventCreate = true }
                    },
                    onEdit: { event in
                        withAnimation(.snappy(duration: 0.25)) { selectedMerchantEvent = event }
                    }
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if isShowingBusinessVerification {
                MerchantBusinessVerificationView(
                    onBack: {
                        withAnimation(.snappy(duration: 0.25)) { isShowingBusinessVerification = false }
                    },
                    onSubmit: { submission in
                        withAnimation(.snappy(duration: 0.28)) {
                            submittedVerification = submission
                            isShowingBusinessVerification = false
                            isShowingVerificationPending = true
                        }
                    },
                    onSubmitToServer: { await viewModel.submitVerification($0) }
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if isShowingVerificationPending, let submittedVerification {
                MerchantVerificationPendingView(
                    submission: submittedVerification,
                    onBack: {
                        withAnimation(.snappy(duration: 0.25)) {
                            isShowingVerificationPending = false
                            isShowingBusinessVerification = true
                        }
                    },
                    onResubmitDocuments: {
                        withAnimation(.snappy(duration: 0.25)) {
                            isShowingVerificationPending = false
                            isShowingBusinessVerification = true
                        }
                    },
                    verification: viewModel.verification
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if isShowingReportStatus, let submittedReport {
                MerchantReportStatusView(
                    submission: submittedReport,
                    onBack: {
                        withAnimation(.snappy(duration: 0.25)) { isShowingReportStatus = false }
                    },
                    onReturnToReviews: {
                        withAnimation(.snappy(duration: 0.25)) {
                            isShowingReportStatus = false
                            isShowingReviewReport = false
                            self.submittedReport = nil
                            selectedReview = nil
                            selectedTab = .reviews
                        }
                    }
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if isShowingReviewReport, let selectedReview {
                MerchantReviewReportView(
                    review: selectedReview,
                    onBack: {
                        withAnimation(.snappy(duration: 0.25)) { isShowingReviewReport = false }
                    },
                    onSubmit: { reason, details in
                        Task {
                            guard let reportNumber = await viewModel.reportReview(
                                reviewId: selectedReview.id,
                                reasonText: reason,
                                detail: details
                            ) else { return }
                            withAnimation(.snappy(duration: 0.28)) {
                                submittedReport = MerchantReportSubmission(
                                    review: selectedReview,
                                    reason: reason,
                                    details: details,
                                    reportNumber: reportNumber
                                )
                                isShowingReviewReport = false
                                isShowingReportStatus = true
                            }
                        }
                    }
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if let selectedReplyEdit {
                MerchantReplyEditView(
                    review: selectedReplyEdit,
                    initialReply: replyDrafts[selectedReplyEdit.id] ?? selectedReplyEdit.reply ?? "",
                    onBack: {
                        withAnimation(.snappy(duration: 0.25)) { self.selectedReplyEdit = nil }
                    },
                    onSave: { reply in
                        replyDrafts[selectedReplyEdit.id] = reply
                        Task { await viewModel.saveReply(reviewId: selectedReplyEdit.id, content: reply) }
                    },
                    onDelete: {
                        Task {
                            guard await viewModel.saveReply(reviewId: selectedReplyEdit.id, content: "") else { return }
                            withAnimation(.snappy(duration: 0.25)) {
                                replyDrafts[selectedReplyEdit.id] = ""
                                self.selectedReplyEdit = nil
                            }
                        }
                    }
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if let selectedStoreDestination, selectedStoreDestination == .settings {
                MerchantStorePolicyEditView(
                    draft: $storePolicyDraft,
                    onSave: policySaver
                ) {
                    withAnimation(.snappy(duration: 0.25)) { self.selectedStoreDestination = nil }
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if let selectedStoreDestination, selectedStoreDestination == .basicInfo {
                MerchantStoreInfoEditView(
                    draft: $storeInfoDraft,
                    onSave: storeInfoSaver
                ) {
                    withAnimation(.snappy(duration: 0.25)) { self.selectedStoreDestination = nil }
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if let selectedStoreDestination, selectedStoreDestination == .operationInfo {
                MerchantOperationInfoEditView(
                    draft: $operationInfoDraft,
                    onSave: operationInfoSaver
                ) {
                    withAnimation(.snappy(duration: 0.25)) { self.selectedStoreDestination = nil }
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if let selectedStoreDestination, selectedStoreDestination == .menu {
                MerchantMenuManagementView(
                    onBack: {
                        withAnimation(.snappy(duration: 0.25)) { self.selectedStoreDestination = nil }
                    },
                    serverItems: viewModel.products,
                    onSaveItem: productSaver,
                    onDeleteItem: productDeleter
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if let selectedStoreDestination, selectedStoreDestination == .photos {
                MerchantPhotoManagementView(
                    placeId: viewModel.placeId,
                    storeName: viewModel.place?.name,
                    onBack: {
                        withAnimation(.snappy(duration: 0.25)) { self.selectedStoreDestination = nil }
                    }
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if let selectedStoreDestination {
                MerchantStoreDestinationPreviewView(destination: selectedStoreDestination) {
                    withAnimation(.snappy(duration: 0.25)) { self.selectedStoreDestination = nil }
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if let selectedReview {
                MerchantReviewDetailView(
                    review: selectedReview,
                    existingReply: selectedReview.reply,
                    onBack: {
                        withAnimation(.snappy(duration: 0.25)) { self.selectedReview = nil }
                    },
                    onReport: {
                        withAnimation(.snappy(duration: 0.25)) { isShowingReviewReport = true }
                    },
                    onSaveDraft: { replyDrafts[selectedReview.id] = $0 },
                    onSubmitReply: { reply in
                        replyDrafts[selectedReview.id] = reply
                        Task { await viewModel.saveReply(reviewId: selectedReview.id, content: reply) }
                    }
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                switch selectedTab {
                case .home:
                    MerchantHomeView(
                        onSelectTab: { selectedTab = $0 },
                        onSelectEvents: {
                            withAnimation(.snappy(duration: 0.25)) {
                                selectedTab = .store
                                isShowingEventManagement = true
                            }
                        },
                        onSelectStoreDestination: { destination in
                            withAnimation(.snappy(duration: 0.25)) {
                                selectedTab = .store
                                selectedStoreDestination = destination
                            }
                        },
                        dashboard: viewModel.dashboard,
                        operatingHours: viewModel.place?.operatingHours,
                        notificationSummary: viewModel.notificationSummary,
                        unreadNotificationCount: viewModel.unreadNotificationCount,
                        onReadNotifications: { Task { await viewModel.markNotificationsAsRead() } },
                        onShowNotifications: {
                            withAnimation(.snappy(duration: 0.25)) { isShowingNotifications = true }
                        }
                    )
                    .refreshable { await viewModel.load() }
                case .reviews:
                    MerchantReviewManagementView(
                        replyDrafts: replyDrafts,
                        serverReviews: viewModel.reviews,
                        totalCount: viewModel.dashboard?.totalReviewCount,
                        hasMoreReviews: viewModel.hasMoreReviews,
                        isLoadingMoreReviews: viewModel.isLoadingMoreReviews,
                        onLoadMoreReviews: { Task { await viewModel.loadMoreReviews() } },
                        unansweredCount: viewModel.dashboard?.unansweredReviewCount,
                        onChangeFilter: { filter in Task { await viewModel.changeReviewFilter(filter) } },
                        onSelectReview: { review in
                        withAnimation(.snappy(duration: 0.25)) {
                            if review.reply == nil {
                                selectedReview = review
                            } else {
                                selectedReplyEdit = review
                            }
                        }
                    })
                    .refreshable { await viewModel.load() }
                case .store:
                    MerchantStoreManagementView(
                        onSelectDestination: { destination in
                            withAnimation(.snappy(duration: 0.25)) { selectedStoreDestination = destination }
                        },
                        storeName: viewModel.place?.name,
                        serverIsPublic: viewModel.dashboard?.publiclyVisible,
                        onChangeVisibility: visibilitySaver
                    )
                case .more:
                    VStack(spacing: 20) {
                        ComingSoonView(title: "사업자 더보기")
                        Button {
                            withAnimation(.snappy(duration: 0.25)) {
                                // 이미 신청한 내역이 있으면 진행 상황을 먼저 보여준다
                                if let verification = viewModel.verification {
                                    submittedVerification = MerchantBusinessVerificationSubmission(
                                        businessNumber: verification.registrationNumber,
                                        ownerName: verification.representativeName,
                                        documentName: verification.documentName,
                                        submittedAt: DateText.date(from: verification.submittedAt) ?? Date()
                                    )
                                    isShowingVerificationPending = true
                                } else {
                                    isShowingBusinessVerification = true
                                }
                            }
                        } label: {
                            Text(viewModel.verification == nil ? "사업자 인증 신청" : "사업자 인증 진행 상황")
                                .font(.system(size: 14, weight: .heavy))
                                .foregroundStyle(Color.mossPrimaryGreen)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                                .background(Color.mossSageSoft, in: RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                        Button(action: onExit) {
                            Text("일반 사용자 화면으로 돌아가기")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Color.mossPrimaryGreen)
                        }
                        .padding(.bottom, 24)
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // 알림 목록은 Figma에 하단 탭이 없다
            if !isShowingNotifications {
                merchantTabBar
            }
        }
        .background(Color.mossBackground.ignoresSafeArea())
        .task { await viewModel.load() }
        .onReceive(viewModel.$events) { events in
            if let events { merchantEvents = events }
        }
        .onReceive(viewModel.$place) { place in
            guard let place else { return }
            storeInfoDraft = MerchantStoreInfoDraft(place: place)
            operationInfoDraft = MerchantOperationInfoDraft(place: place)
            storePolicyDraft = MerchantStorePolicyDraft(place: place)
        }
        .alert("안내", isPresented: Binding(
            get: { viewModel.alertMessage != nil },
            set: { if !$0 { viewModel.alertMessage = nil } }
        )) {
            Button("확인", role: .cancel) { }
        } message: {
            Text(viewModel.alertMessage ?? "")
        }
    }

    // MARK: - 서버 저장
    // 매장 정보를 불러오지 못한 샘플 화면에서는 nil을 넘겨 화면에서만 반영한다

    private var storeInfoSaver: ((MerchantStoreInfoDraft) async -> Bool)? {
        guard viewModel.place != nil else { return nil }
        return { await viewModel.saveStoreInfo($0) }
    }

    private var operationInfoSaver: ((MerchantOperationInfoDraft) async -> Bool)? {
        guard viewModel.place != nil else { return nil }
        return { await viewModel.saveOperationInfo($0) }
    }

    private var policySaver: ((MerchantStorePolicyDraft) async -> Bool)? {
        guard viewModel.place != nil else { return nil }
        return { await viewModel.savePolicy($0) }
    }

    private var productSaver: ((MerchantMenuItem) async -> MerchantMenuItem?)? {
        guard viewModel.products != nil else { return nil }
        return { await viewModel.saveProduct($0) }
    }

    private var productDeleter: ((MerchantMenuItem) async -> Bool)? {
        guard viewModel.products != nil else { return nil }
        return { await viewModel.deleteProduct($0) }
    }

    private var visibilitySaver: ((Bool) async -> Bool)? {
        guard viewModel.place != nil else { return nil }
        return { await viewModel.setPublic($0) }
    }

    /// 알림 종류에 맞는 화면으로 이동한다
    private func openNotificationTarget(_ kind: MerchantNotificationKind) {
        withAnimation(.snappy(duration: 0.25)) {
            isShowingNotifications = false
            switch kind {
            case .review: selectedTab = .reviews
            case .event: isShowingEventManagement = true
            case .report, .verification: selectedTab = .store
            case .other: selectedTab = .home
            }
        }
    }

    private var merchantTabBar: some View {
        HStack(spacing: 0) {
            ForEach(MerchantTab.allCases) { tab in
                Button {
                    selectedTab = tab
                    isShowingBusinessVerification = false
                    isShowingVerificationPending = false
                    submittedVerification = nil
                    selectedReview = nil
                    selectedReplyEdit = nil
                    selectedStoreDestination = nil
                    isShowingEventManagement = false
                    isShowingEventCreate = false
                    selectedMerchantEvent = nil
                    isShowingReviewReport = false
                    isShowingReportStatus = false
                    submittedReport = nil
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 20, weight: selectedTab == tab ? .semibold : .regular))
                        Text(tab.rawValue)
                            .font(.system(size: 11, weight: selectedTab == tab ? .heavy : .medium))
                    }
                    .foregroundStyle(selectedTab == tab ? Color.mossPrimaryGreen : Color.mossTextMuted)
                    .frame(maxWidth: .infinity)
                    .frame(height: 61)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .background(Color.mossSurface)
        .overlay(alignment: .top) { Color.mossLine.frame(height: 1) }
    }
}

private struct MerchantHomeView: View {
    let onSelectTab: (MerchantTab) -> Void
    let onSelectEvents: () -> Void
    let onSelectStoreDestination: (MerchantStoreDestination) -> Void
    /// 서버 대시보드. nil이면 화면 확인용 샘플 값을 보여준다.
    var dashboard: BusinessDashboardDTO? = nil
    var operatingHours: String? = nil
    var notificationSummary: String? = nil
    var unreadNotificationCount = 0
    /// 알림 요약을 닫으면 호출한다. (모두 읽음 처리)
    var onReadNotifications: (() -> Void)? = nil
    /// 넘겨주면 종을 눌렀을 때 요약 대신 알림 목록을 연다
    var onShowNotifications: (() -> Void)? = nil
    @State private var isShowingNotice = false

    private var reviewChangeCaption: String {
        guard let dashboard else { return "최근 7일 +18%" }
        let change = dashboard.reviewCountChange
        return "최근 7일 \(change >= 0 ? "+" : "")\(change)건"
    }

    private var reportCount: Int { dashboard?.pendingInfoErrorReportCount ?? 1 }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    greeting
                    storeStatusCard
                    statistics
                    reportAlert
                    quickTasks
                    recentReviews
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 18)
            }
        }
        .background(Color.mossBackground.ignoresSafeArea())
        .alert("알림", isPresented: $isShowingNotice) {
            Button("확인", role: .cancel) { onReadNotifications?() }
        } message: {
            Text(notificationSummary ?? "새로운 매장 알림이 없어요.")
        }
    }

    private var header: some View {
        HStack {
            Color.clear.frame(width: 40, height: 40)
            Spacer()
            Text("사업자 홈")
                .font(.system(size: 16, weight: .heavy))
                .foregroundStyle(Color.mossTextPrimary)
            Spacer()
            Button {
                if let onShowNotifications {
                    onShowNotifications()
                } else {
                    isShowingNotice = true
                }
            } label: {
                Image(systemName: "bell")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Color.mossBrandSage)
                    .frame(width: 40, height: 40)
                    .overlay(alignment: .topTrailing) {
                        if unreadNotificationCount > 0 {
                            Circle()
                                .fill(Color.mossError)
                                .frame(width: 8, height: 8)
                                .overlay(Circle().stroke(Color.mossBackground, lineWidth: 1.5))
                                .offset(x: -9, y: 9)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
            }
            .accessibilityLabel(unreadNotificationCount > 0 ? "알림, 읽지 않은 알림 \(unreadNotificationCount)개" : "알림")
            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: unreadNotificationCount)
        }
        .padding(.horizontal, 20)
        .frame(height: 60)
    }

    private var greeting: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text(dashboard == nil ? "안녕하세요, 김민지 사장님" : "안녕하세요, 사장님")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.mossBrandSage)
                Text(dashboard?.placeName ?? "에이밍 스터디카페")
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(Color.mossTextPrimary)
            }
            Spacer()
            Text(dashboard.map { $0.publiclyVisible ? "공개 중" : "비공개" } ?? "영업 중")
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(Color.mossPrimaryGreen)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Color.mossSageSoft, in: RoundedRectangle(cornerRadius: 8))
        }
    }

    private var storeStatusCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("오늘의 매장 상태")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.mossSageTint)
                    Text(dashboard.map { $0.publiclyVisible ? "고객 앱에 노출 중이에요" : "고객 앱에 숨겨져 있어요" } ?? "정상 운영 중이에요")
                        .font(.system(size: 18, weight: .black))
                        .foregroundStyle(.white)
                }
                Spacer()
                Text(operatingHours ?? "09:00–23:00")
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.mossPrimaryGreen, in: RoundedRectangle(cornerRadius: 16))
    }

    private var statistics: some View {
        HStack(spacing: 10) {
            statCard(title: "전체 리뷰", value: "\(dashboard?.totalReviewCount ?? 127)", caption: reviewChangeCaption, icon: "star") {
                onSelectTab(.reviews)
            }
            statCard(title: "답글 대기", value: "\(dashboard?.unansweredReviewCount ?? 3)건", caption: dashboard == nil ? "오늘 2건 도착" : "답글을 기다리는 리뷰", icon: "bubble.left") {
                onSelectTab(.reviews)
            }
            statCard(title: "진행 이벤트", value: "\(dashboard?.activeEventCount ?? 1)", caption: dashboard == nil ? "오늘 종료 예정" : "진행 중인 이벤트", icon: "eye") {
                onSelectEvents()
            }
        }
    }

    private func statCard(title: String, value: String, caption: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(title)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.mossTextMuted)
                    Spacer(minLength: 2)
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.mossPrimaryGreen)
                }
                Text(value)
                    .font(.system(size: 22, weight: .black))
                    .foregroundStyle(Color.mossTextPrimary)
                Text(caption)
                    .font(.system(size: 10))
                    .foregroundStyle(Color.mossPrimaryGreen)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var reportAlert: some View {
        Button {
            onSelectTab(.store)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "pencil")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(Color.mossWarning)
                VStack(alignment: .leading, spacing: 5) {
                    Text(reportCount > 0 ? "정보 오류 제보가 \(reportCount)건 왔어요" : "새로운 정보 오류 제보가 없어요")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.mossWarning)
                    Text(reportCount > 0 ? "제보 내용을 확인한 뒤 매장 정보를 수정해 주세요" : "매장 정보가 최신 상태인지 가끔 확인해 주세요")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.mossWarning)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: 0xFFF8F0), in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.mossWarning, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }

    private var quickTasks: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("빠른 업무")
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Color.mossTextPrimary)
            HStack(spacing: 10) {
                quickTask("text.bubble", title: "리뷰 답변") { onSelectTab(.reviews) }
                quickTask("clock", title: "영업시간") { onSelectStoreDestination(.operationInfo) }
                quickTask("shippingbox", title: "메뉴 관리") { onSelectStoreDestination(.menu) }
                quickTask("photo", title: "사진 관리") { onSelectStoreDestination(.photos) }
            }
        }
    }

    private func quickTask(_ icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Color.mossPrimaryGreen)
                Text(title)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.mossBrandSage)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private var latestReview: DashboardReviewDTO? { dashboard?.recentReviews?.first }

    private var recentReviews: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("최근 리뷰")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(Color.mossTextPrimary)
                Spacer()
                Button("전체 보기") { onSelectTab(.reviews) }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.mossPrimaryGreen)
            }
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(latestReview == nil ? "공부하는 만쥬" : "MoSS 사용자")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(Color.mossTextPrimary)
                        Text(latestReview.map { DateText.day(from: $0.createdAt) } ?? "오늘 · 오후 2:18")
                            .font(.system(size: 10))
                            .foregroundStyle(Color.mossTextMuted)
                    }
                    Spacer()
                    Label(latestReview?.rating.map { String(format: "%.1f", $0) } ?? "5.0", systemImage: "star")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(Color.mossWarning)
                }
                Text(latestReview?.content ?? "매장이 너무 조용해서 좋습니다. 푸드존에선 술이랑 안주도 먹으면서 공부를 할 수 있어서 졸릴 때 자주 애용합니다. 여기서 술 자격증 땄습니다. 항상 감사합니다 사장님^^")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.mossBrandSage)
                    .lineSpacing(4)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(13)
            .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

private struct MerchantStoreDestinationPreviewView: View {
    let destination: MerchantStoreDestination
    let onBack: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.mossTextPrimary)
                        .frame(width: 40, height: 40)
                }
                .accessibilityLabel("매장 관리로 돌아가기")
                Spacer()
                Text(destination.rawValue)
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(Color.mossTextPrimary)
                Spacer()
                Color.clear.frame(width: 40, height: 40)
            }
            .padding(.horizontal, 20)
            .frame(height: 60)
            Text("이 화면은 Figma 순서에 따라 다음 단계에서 구현합니다.")
                .font(.system(size: 13))
                .foregroundStyle(Color.mossTextMuted)
                .padding(.horizontal, 24)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.mossBackground.ignoresSafeArea())
    }
}
