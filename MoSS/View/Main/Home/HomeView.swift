import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var session: SessionManager
    @StateObject private var homeViewModel = HomeViewModel()
    @StateObject private var reviewViewModel = ReviewViewModel()
    @StateObject private var reportViewModel = ReportViewModel()
    @State private var selectedTab = "홈"
    @State private var searchText = ""
    @State private var selectedPlace: Place?
    @State private var savedPlaceIDs: Set<String> = []
    /// 서버 응답으로 찜 목록을 바꿀 때는 다시 서버에 반영하지 않기 위한 표시
    @State private var isApplyingServerFavorites = false
    @State private var favoritesSortOrder = "거리순"
    @State private var selectedMapPlaceID = "aiming"
    @State private var placeSortOrder = "거리순"
    @State private var selectedReview: PlaceReview?
    @State private var submittedReviews: [PlaceReview] = []
    @State private var reviewPlaces: [String: Place] = [:]
    @State private var removedReviewIDs: Set<String> = []
    @State private var editedReviews: [String: PlaceReview] = [:]
    @State private var isShowingReviewWrite = false
    @State private var isShowingReviewEdit = false
    @State private var isShowingReviewDeleteConfirmation = false
    @State private var isShowingReviewDeleteRecovery = false
    @State private var isShowingReviewReport = false
    @State private var isShowingInfoErrorReport = false
    @State private var isShowingInfoErrorReportResult = false
    @State private var submittedInfoErrorReport: ReportRecord?
    @State private var reviewDeletedAt = Date()
    @State private var isShowingLocationPermission = false
    @State private var isShowingReviewList = false
    @State private var isShowingMyReviewList = false
    @State private var isReturningToMyReviewList = false
    @State private var isShowingReportHistory = false
    @State private var isShowingStudySpotReport = false
    @State private var selectedReport: ReportRecord?
    @State private var isShowingAccountDeletionComplete = false
    @State private var isShowingProfileEdit = false
    @State private var isShowingPasswordChange = false
    @State private var isShowingSchoolSetting = false
    @State private var isShowingMerchantPreview = false

    private var places: [Place] { homeViewModel.places }

    private var alertMessage: String? {
        homeViewModel.alertMessage ?? reviewViewModel.alertMessage ?? reportViewModel.alertMessage
    }

    private var selectedMapPlace: Place? {
        places.first(where: { $0.id == selectedMapPlaceID }) ?? places.first
    }

    private var sortedPlaces: [Place] {
        switch placeSortOrder {
        case "이름순": places.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        case "가격 낮은순": places.sorted { $0.hourlyPrice < $1.hourlyPrice }
        default: places.sorted { $0.distanceInMeters < $1.distanceInMeters }
        }
    }

    private var hasVisibleReviews: Bool {
        let placeReviews = submittedReviews.filter { reviewPlaces[$0.id]?.id == selectedPlace?.id }
        return (placeReviews + reviewViewModel.placeReviews).contains { !removedReviewIDs.contains($0.id) }
    }

    var body: some View {
        Group {
            if isShowingAccountDeletionComplete {
                AccountDeletionCompleteView(
                    // 탈퇴 요청이 접수되면 이 기기의 로그인도 해제한다
                    onBack: { session.logoutLocally() }
                )
            } else if isShowingPasswordChange {
                PasswordChangeView(onBack: { isShowingPasswordChange = false })
            } else if isShowingSchoolSetting {
                SchoolSettingView(onBack: {
                    isShowingSchoolSetting = false
                    // 거리 기준이 바뀌었을 수 있어 장소 거리를 다시 불러온다
                    Task { await loadHome() }
                })
            } else if isShowingProfileEdit {
                ProfileEditView(onBack: { isShowingProfileEdit = false })
            } else if isShowingMerchantPreview {
                MerchantWorkspaceView(onExit: { isShowingMerchantPreview = false })
            } else if isShowingReviewWrite, let selectedPlace {
                ReviewWriteView(
                    place: selectedPlace,
                    onClose: { isShowingReviewWrite = false },
                    onSubmit: { review in
                        Task {
                            guard await reviewViewModel.write(review: review, placeId: selectedPlace.id) else { return }
                            isShowingReviewWrite = false
                            isShowingReviewList = true
                            selectedReview = nil
                        }
                    },
                    onSubmitWithPhotos: { review, photos in
                        guard await reviewViewModel.write(review: review, placeId: selectedPlace.id, photos: photos) else { return }
                        isShowingReviewWrite = false
                        isShowingReviewList = true
                        selectedReview = nil
                    }
                )
            } else if isShowingReviewReport, let selectedReview {
                ReviewReportView(
                    review: selectedReview,
                    onBack: { isShowingReviewReport = false },
                    onSubmit: { reason, details in
                        await reviewViewModel.report(reviewId: selectedReview.id, reasonText: reason, detail: details)
                    }
                )
            } else if isShowingReviewDeleteRecovery, let selectedReview {
                ReviewDeleteRecoveryView(
                    deletedAt: reviewDeletedAt,
                    onRestore: {
                        Task {
                            guard await reviewViewModel.restore(reviewId: selectedReview.id) else { return }
                            isShowingReviewDeleteRecovery = false
                            self.selectedReview = nil
                            isShowingReviewList = true
                        }
                    },
                    onReviewList: {
                        isShowingReviewDeleteRecovery = false
                        self.selectedReview = nil
                        isShowingReviewList = true
                    }
                )
            } else if isShowingReviewEdit, let selectedReview, let selectedPlace {
                ReviewEditView(
                    place: selectedPlace,
                    review: selectedReview,
                    onBack: { isShowingReviewEdit = false },
                    onSave: { updatedReview in
                        Task {
                            guard let savedReview = await reviewViewModel.update(review: updatedReview) else { return }
                            self.selectedReview = savedReview
                            isShowingReviewEdit = false
                        }
                    }
                )
            } else if let selectedReview, let selectedPlace {
                ReviewDetailView(
                    place: selectedPlace,
                    review: selectedReview,
                    isShowingDeleteConfirmation: $isShowingReviewDeleteConfirmation,
                    onBack: {
                        self.selectedReview = nil
                        if isReturningToMyReviewList {
                            isReturningToMyReviewList = false
                            isShowingMyReviewList = true
                        }
                    },
                    onEdit: {
                        selectedTab = "마이"
                        isShowingReviewEdit = true
                    },
                    onReport: { isShowingReviewReport = true },
                    onDelete: {
                        isShowingReviewDeleteConfirmation = false
                        Task {
                            guard let deletedAt = await reviewViewModel.delete(reviewId: selectedReview.id) else { return }
                            reviewDeletedAt = deletedAt
                            isShowingReviewDeleteRecovery = true
                        }
                    }
                )
            } else if isShowingReviewList, let selectedPlace {
                ReviewListView(
                    place: selectedPlace,
                    submittedReviews: $submittedReviews,
                    reviewPlaces: $reviewPlaces,
                    removedReviewIDs: $removedReviewIDs,
                    editedReviews: $editedReviews,
                    onBack: {
                        isShowingReviewList = false
                        selectedTab = "홈"
                    },
                    onSelectReview: { selectedReview = $0 },
                    onWriteReview: { isShowingReviewWrite = true },
                    serverReviews: reviewViewModel.placeReviews,
                    reviewCount: reviewViewModel.reviewCount,
                    noisePercentages: reviewViewModel.noisePercentages().map { ($0.quiet, $0.normal) },
                    hasMoreReviews: reviewViewModel.hasMorePlaceReviews,
                    isLoadingMoreReviews: reviewViewModel.isLoadingMorePlaceReviews,
                    onLoadMoreReviews: { Task { await reviewViewModel.loadMorePlaceReviews() } }
                )
                .refreshable { await loadPlace(placeId: selectedPlace.id) }
            } else if isShowingLocationPermission {
                LocationPermissionView(
                    searchText: $searchText,
                    onBack: { isShowingLocationPermission = false },
                    onSearchRegion: {
                        isShowingLocationPermission = false
                        selectedTab = "검색"
                    },
                    onAuthorized: {
                        isShowingLocationPermission = false
                        Task { await loadHome() }
                    }
                )
            } else if isShowingInfoErrorReport, let selectedPlace {
                InfoErrorReportView(
                    place: selectedPlace,
                    onBack: { isShowingInfoErrorReport = false },
                    onSubmit: { submittedReport in
                        Task {
                            guard let report = await reportViewModel.submitInfoError(
                                placeId: selectedPlace.id,
                                draft: submittedReport
                            ) else { return }
                            withAnimation(.snappy(duration: 0.3)) {
                                submittedInfoErrorReport = report
                                isShowingInfoErrorReport = false
                                isShowingInfoErrorReportResult = true
                                selectedTab = "마이"
                            }
                        }
                    }
                )
            } else if isShowingInfoErrorReportResult, let submittedInfoErrorReport {
                InfoErrorReportResultView(
                    report: submittedInfoErrorReport,
                    onViewLocalDetails: {
                        withAnimation(.snappy(duration: 0.28)) {
                            isShowingInfoErrorReportResult = false
                            selectedPlace = nil
                            selectedTab = "마이"
                            selectedReport = submittedInfoErrorReport
                        }
                    },
                    onReturnToPlace: {
                        withAnimation(.snappy(duration: 0.25)) {
                            isShowingInfoErrorReportResult = false
                            self.submittedInfoErrorReport = nil
                            selectedTab = "홈"
                        }
                    }
                )
            } else if let selectedReport {
                ReportDetailView(
                    report: selectedReport,
                    onBack: {
                        self.selectedReport = nil
                        isShowingReportHistory = true
                    }
                )
            } else if isShowingStudySpotReport {
                StudySpotReportView(
                    onBack: { isShowingStudySpotReport = false },
                    onSubmit: { await reportViewModel.submitStudySpot($0) }
                )
            } else if isShowingReportHistory {
                ReportHistoryView(
                    reports: $reportViewModel.reports,
                    onBack: { isShowingReportHistory = false },
                    onSelectReport: { selectedReport = $0 },
                    onReportNewSpot: { isShowingStudySpotReport = true }
                )
                .task { await reportViewModel.loadReports() }
                .refreshable { await reportViewModel.loadReports() }
            } else if isShowingMyReviewList {
                MyReviewListView(
                    submittedReviews: $submittedReviews,
                    reviewPlaces: $reviewPlaces,
                    editedReviews: $editedReviews,
                    onBack: { isShowingMyReviewList = false },
                    onSelectReview: { place, review in
                        isShowingMyReviewList = false
                        isReturningToMyReviewList = true
                        selectedPlace = place
                        selectedReview = review
                        selectedTab = "마이"
                    },
                    serverReviews: reviewViewModel.myReviews
                )
                .task { await reviewViewModel.loadMyReviews() }
                .refreshable { await reviewViewModel.loadMyReviews() }
            } else if let selectedPlace {
                PlaceDetailView(
                    place: homeViewModel.detailPlace(fallback: selectedPlace),
                    savedPlaceIDs: $savedPlaceIDs,
                    onBack: {
                        withAnimation(.snappy(duration: 0.28)) {
                            self.selectedPlace = nil
                        }
                    },
                    onShowReviews: { isShowingReviewList = true },
                    onWriteReview: { isShowingReviewWrite = true },
                    onReport: { isShowingInfoErrorReport = true },
                    detail: homeViewModel.placeDetail,
                    events: homeViewModel.placeEvents,
                    recentReviews: reviewViewModel.placeReviews,
                    reviewCount: reviewViewModel.reviewCount
                )
                .refreshable { await loadPlace(placeId: selectedPlace.id) }
            } else if selectedTab == "홈" {
                if session.isGuest {
                    GuestPreviewView(
                        searchText: $searchText,
                        onSearch: { selectedTab = "검색" },
                        onSelectPlace: { selectedPlace = $0 },
                        onLogin: { Task { await session.logout() } },
                        places: places
                    )
                } else {
                    homeContent
                        .refreshable { await loadHome() }
                }
            } else if selectedTab == "검색" {
                SearchView(
                    searchText: $searchText,
                    onBack: { selectedTab = "홈" },
                    onPlaceSelected: { selectedPlace = $0 },
                    fallbackPlaces: places
                )
            } else if selectedTab == "찜" {
                FavoritesView(
                    savedPlaceIDs: $savedPlaceIDs,
                    sortOrder: $favoritesSortOrder,
                    onExplore: { selectedTab = "홈" },
                    onSelectPlace: { place in
                        withAnimation(.snappy(duration: 0.28)) {
                            selectedPlace = place
                        }
                    },
                    places: homeViewModel.places(for: savedPlaceIDs)
                )
                .task { await refreshFavorites() }
                .refreshable { await refreshFavorites() }
            } else if selectedTab == "마이" {
                MyPageView(
                    onShowFavorites: { selectedTab = "찜" },
                    onShowMyReviews: { isShowingMyReviewList = true },
                    onShowReportHistory: { isShowingReportHistory = true },
                    onAccountDeletionComplete: { isShowingAccountDeletionComplete = true },
                    onShowProfileEdit: { isShowingProfileEdit = true },
                    onShowMerchantPreview: { isShowingMerchantPreview = true },
                    onShowPasswordChange: { isShowingPasswordChange = true },
                    onShowSchoolSetting: { isShowingSchoolSetting = true }
                )
            } else {
                ComingSoonView(title: selectedTab)
            }
        }
        .background(Color.mossBackground.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !isShowingMerchantPreview && !isShowingReviewDeleteConfirmation && !isShowingInfoErrorReport && !isShowingStudySpotReport && !isShowingReviewWrite && (!isShowingReviewList || selectedReview != nil || !hasVisibleReviews) {
                bottomNavigation
            }
        }
        .task { await loadHome() }
        .task(id: selectedPlace?.id) {
            guard let placeId = selectedPlace?.id else { return }
            await loadPlace(placeId: placeId)
        }
        .onChange(of: savedPlaceIDs) { oldIDs, newIDs in
            syncFavorites(from: oldIDs, to: newIDs)
        }
        .alert("안내", isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { clearAlerts() } }
        )) {
            Button("확인", role: .cancel) { clearAlerts() }
        } message: {
            Text(alertMessage ?? "")
        }
    }

    // MARK: - 서버 통신

    private func loadHome() async {
        let favoriteIDs = await homeViewModel.loadHome(isGuest: session.isGuest)
        if let firstPlace = homeViewModel.places.first, !places.contains(where: { $0.id == selectedMapPlaceID }) {
            selectedMapPlaceID = firstPlace.id
        }
        applyServerFavorites(favoriteIDs)
        if !session.isGuest {
            await reviewViewModel.loadMyReviews()
        }
    }

    private func loadPlace(placeId: String) async {
        let isFavorited = await homeViewModel.loadDetail(placeId: placeId)
        await reviewViewModel.loadPlaceReviews(placeId: placeId)
        // 상세 응답의 찜 여부를 화면의 찜 목록에 맞춘다
        if let isFavorited, !session.isGuest {
            var ids = savedPlaceIDs
            if isFavorited { ids.insert(placeId) } else { ids.remove(placeId) }
            applyServerFavorites(ids)
        }
    }

    private func refreshFavorites() async {
        guard !session.isGuest else { return }
        applyServerFavorites(await homeViewModel.loadFavorites())
    }

    private func applyServerFavorites(_ ids: Set<String>?) {
        guard let ids, ids != savedPlaceIDs else { return }
        isApplyingServerFavorites = true
        savedPlaceIDs = ids
    }

    private func syncFavorites(from oldIDs: Set<String>, to newIDs: Set<String>) {
        if isApplyingServerFavorites {
            isApplyingServerFavorites = false
            return
        }
        guard !session.isGuest else {
            homeViewModel.alertMessage = "로그인 후 찜할 수 있어요."
            applyServerFavorites(oldIDs)
            return
        }
        Task {
            let isSynced = await homeViewModel.syncFavorites(from: oldIDs, to: newIDs)
            if !isSynced { applyServerFavorites(oldIDs) }
        }
    }

    private func clearAlerts() {
        homeViewModel.alertMessage = nil
        reviewViewModel.alertMessage = nil
        reportViewModel.alertMessage = nil
    }

    private var homeContent: some View {
        VStack(spacing: 0) {
            mapSection
            nearbySection
        }
    }

    private var mapSection: some View {
        GeometryReader { geometry in
            ZStack(alignment: .top) {
                Image("HomeMap")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()
                    .accessibilityHidden(true)

                VStack(spacing: 0) {
                    HStack {
                        Text("9:41").font(.system(size: 14, weight: .bold))
                        Spacer()
                        HStack(spacing: 5) {
                            Image(systemName: "cellularbars")
                            Image(systemName: "wifi")
                            Image(systemName: "battery.100")
                        }
                        .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(Color.mossTextPrimary)
                    .padding(.horizontal, 24)
                    .frame(height: 60)

                    HStack(spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass").foregroundStyle(Color.mossBrandSage)
                            TextField("내 주변 조용한 공부 스팟 검색", text: $searchText)
                                .font(.system(size: 13))
                                .submitLabel(.search)
                                .onSubmit { selectedTab = "검색" }
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 48)
                        .background(Color.mossSurface, in: Capsule())
                        .shadow(color: Color.mossTextPrimary.opacity(0.15), radius: 12, y: 5)

                        Button { selectedTab = "검색" } label: {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 48, height: 48)
                                .background(Color.mossPrimaryGreen, in: Circle())
                                .shadow(color: Color.mossTextPrimary.opacity(0.15), radius: 12, y: 5)
                        }
                        .accessibilityLabel("검색 및 필터")
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    Spacer()
                }

                if let selectedMapPlace {
                    Button {
                        selectedPlace = selectedMapPlace
                    } label: {
                        VStack(spacing: 0) {
                            Text("\(selectedMapPlace.name)   \(selectedMapPlace.price.replacingOccurrences(of: "시간당 ", with: ""))/h")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(Color.mossPrimaryGreen, in: RoundedRectangle(cornerRadius: 12))
                            Image(systemName: "triangle.fill")
                                .font(.system(size: 11))
                                .rotationEffect(.degrees(180))
                                .foregroundStyle(Color.mossPrimaryGreen)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(selectedMapPlace.name), \(selectedMapPlace.price). 장소 상세 보기")
                    .position(x: geometry.size.width * 0.52, y: geometry.size.height * 0.38)
                }

                Image(systemName: "location.circle.fill")
                    .font(.system(size: 38))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, Color.mossPrimaryGreen)
                    .position(x: geometry.size.width * 0.45, y: geometry.size.height * 0.62)

                Button { isShowingLocationPermission = true } label: {
                    Image(systemName: "location.north.circle.fill")
                        .font(.system(size: 42))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Color.mossPrimaryGreen, .white)
                }
                .position(x: geometry.size.width - 42, y: geometry.size.height - 42)
                .accessibilityLabel("위치 권한 안내")
            }
        }
        .frame(height: 412)
    }

    private var nearbySection: some View {
        VStack(spacing: 12) {
            Capsule().fill(Color.mossLine).frame(width: 36, height: 4).padding(.top, 10)
            HStack {
                Text("내 주변 명소 (\(places.count)개)")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(Color.mossTextPrimary)
                Spacer()
                Menu {
                    ForEach(["거리순", "이름순", "가격 낮은순"], id: \.self) { option in
                        Button {
                            withAnimation(.easeInOut(duration: 0.22)) { placeSortOrder = option }
                        } label: {
                            if placeSortOrder == option {
                                Label(option, systemImage: "checkmark")
                            } else {
                                Text(option)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(placeSortOrder)
                        Image(systemName: "chevron.down")
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.mossPrimaryGreen)
                }
            }
            Label(homeViewModel.locationTitle, systemImage: "location.north.fill")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.mossPrimaryGreen)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(Color.mossSageSoft, in: RoundedRectangle(cornerRadius: 10))

            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    if places.isEmpty {
                        Text(homeViewModel.isLoadingPlaces ? "주변 장소를 불러오는 중이에요." : "주변에 등록된 공부 장소가 없어요.\n검색으로 다른 지역의 장소를 찾아보세요.")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.mossTextMuted)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                    }
                    ForEach(sortedPlaces) { place in
                        PlaceCard(place: place) {
                            selectedMapPlaceID = place.id
                            selectedPlace = place
                        }
                    }
                    if session.isGuest {
                        guestPrompt
                    } else {
                        Button {
                            Task { await session.logout() }
                        } label: {
                            Text("로그아웃")
                                .font(.system(size: 14, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .foregroundStyle(Color.mossPrimaryGreen)
                                .background(Color.mossSageSoft, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
                .padding(.bottom, 12)
            }
        }
        .padding(.horizontal, 20)
        .background(Color.mossSurface)
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28))
        .shadow(color: Color.mossTextPrimary.opacity(0.08), radius: 10, y: -4)
    }

    private var guestPrompt: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "heart")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.mossPrimaryGreen)
                    .frame(width: 42, height: 42)
                    .background(Color.mossSageTint, in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text("마음에 드는 장소를 찜해보세요")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(Color.mossTextPrimary)
                    Text("로그인하면 기기 간에도 목록이 저장돼요.")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.mossTextMuted)
                }
                Spacer(minLength: 0)
            }
            Button {
                Task { await session.logout() }
            } label: {
                Text("로그인하고 찜·리뷰 이용")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Color.mossPrimaryGreen, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(15)
        .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 16))
    }

    private var bottomNavigation: some View {
        HStack {
            tabItem("홈", icon: "house")
            tabItem("검색", icon: "magnifyingglass")
            tabItem("찜", icon: "heart")
            tabItem("마이", icon: "person")
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 4)
        .background(Color.mossSurface)
    }

    private func tabItem(_ title: String, icon: String) -> some View {
        Button {
            isShowingReviewEdit = false
            isShowingReviewWrite = false
            isShowingReviewDeleteConfirmation = false
            isShowingReviewDeleteRecovery = false
            isShowingReviewReport = false
            isShowingInfoErrorReport = false
            isShowingInfoErrorReportResult = false
            submittedInfoErrorReport = nil
            selectedReview = nil
            isShowingReviewList = false
            isShowingMyReviewList = false
            isReturningToMyReviewList = false
            isShowingLocationPermission = false
            selectedPlace = nil
            selectedTab = title
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 23, weight: selectedTab == title ? .semibold : .regular))
                Text(title)
                    .font(.system(size: 11, weight: selectedTab == title ? .bold : .medium))
            }
            .foregroundStyle(selectedTab == title ? Color.mossPrimaryGreen : Color.mossTextMuted)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    HomeView().environmentObject(SessionManager())
}
