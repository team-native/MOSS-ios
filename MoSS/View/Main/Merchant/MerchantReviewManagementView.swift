import SwiftUI

struct MerchantReviewRecord: Identifiable, Equatable {
    let id: String
    let author: String
    let date: String
    let rating: String
    let body: String
    let hasPhoto: Bool
    let reply: String?

    static let preview: [MerchantReviewRecord] = [
        MerchantReviewRecord(
            id: "merchant-review-1",
            author: "공부하는 만쥬",
            date: "2026.10.02",
            rating: "5.0",
            body: "매장이 너무 조용해서 좋습니다. 푸드존에선 술이랑 안주도 먹으면서 공부를 할 수 있어서 졸릴 때 자주 애용합니다. 여기서 술 자격증 땄습니다. 항상 감사합니다 사장님^^",
            hasPhoto: true,
            reply: nil
        ),
        MerchantReviewRecord(
            id: "merchant-review-2",
            author: "도토리 클럽 DJ",
            date: "2026.10.01",
            rating: "4.0",
            body: "우-라? 야하... 쁘릿!! 우라라라라-!! 푸하! 쁘릿쁘릿! 하아? 쁘릿... 우라! 야하하하-!!! 쁘-릿!! 하아? 우라라라-!!",
            hasPhoto: false,
            reply: nil
        ),
        MerchantReviewRecord(
            id: "merchant-review-3",
            author: "문이 없어서 항상 불안한 고양이",
            date: "2026.09.29",
            rating: "4.5",
            body: "저희 집보다 여기 스카가 더 좋은 것 같아요. 항상 잘 이용합니다. 싸서 좋아요 ㅎㅎ",
            hasPhoto: true,
            reply: "방문해 주셔서 감사합니다. 편안하게 공부하실 수 있도록 계속 노력하겠습니다."
        )
    ]
}

struct MerchantReviewManagementView: View {
    let onSelectReview: (MerchantReviewRecord) -> Void
    let replyDrafts: [String: String]
    /// 서버에서 불러온 리뷰. nil이면 화면 확인용 샘플을 보여준다.
    let serverReviews: [MerchantReviewRecord]?
    /// 서버의 전체 리뷰 수. 목록은 페이지 단위로 불러와 개수가 다를 수 있다.
    let totalCount: Int?
    let hasMoreReviews: Bool
    let isLoadingMoreReviews: Bool
    let onLoadMoreReviews: (() -> Void)?
    /// 서버의 미답변 리뷰 수 (대시보드 값)
    let unansweredCount: Int?
    /// 필터를 바꾸면 서버에서 다시 불러온다
    let onChangeFilter: ((BusinessReviewFilter) -> Void)?

    init(
        replyDrafts: [String: String] = [:],
        serverReviews: [MerchantReviewRecord]? = nil,
        totalCount: Int? = nil,
        hasMoreReviews: Bool = false,
        isLoadingMoreReviews: Bool = false,
        onLoadMoreReviews: (() -> Void)? = nil,
        unansweredCount: Int? = nil,
        onChangeFilter: ((BusinessReviewFilter) -> Void)? = nil,
        onSelectReview: @escaping (MerchantReviewRecord) -> Void
    ) {
        self.replyDrafts = replyDrafts
        self.serverReviews = serverReviews
        self.totalCount = totalCount
        self.hasMoreReviews = hasMoreReviews
        self.isLoadingMoreReviews = isLoadingMoreReviews
        self.onLoadMoreReviews = onLoadMoreReviews
        self.unansweredCount = unansweredCount
        self.onChangeFilter = onChangeFilter
        self.onSelectReview = onSelectReview
    }

    private var allReviews: [MerchantReviewRecord] { serverReviews ?? MerchantReviewRecord.preview }

    @State private var selectedFilter = "미답변"
    @State private var sortOrder = "최신순"
    @State private var isShowingSearch = false
    @State private var searchInput = ""
    @State private var searchQuery = ""

    /// 리뷰 검색 API가 없어 불러온 리뷰 안에서 내용·답글로 찾는다
    private var searchedReviews: [MerchantReviewRecord] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return allReviews }
        return allReviews.filter {
            $0.body.localizedCaseInsensitiveContains(query)
                || (effectiveReply(for: $0)?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    private var filteredReviews: [MerchantReviewRecord] {
        let reviews: [MerchantReviewRecord]
        switch selectedFilter {
        case "미답변": reviews = searchedReviews.filter { effectiveReply(for: $0) == nil }
        case "답변완료": reviews = searchedReviews.filter { effectiveReply(for: $0) != nil }
        default: reviews = searchedReviews
        }
        switch sortOrder {
        case "오래된순": return reviews.sorted { $0.date < $1.date }
        case "별점 높은순": return reviews.sorted { (Double($0.rating) ?? 0) > (Double($1.rating) ?? 0) }
        case "별점 낮은순": return reviews.sorted { (Double($0.rating) ?? 0) < (Double($1.rating) ?? 0) }
        default: return reviews.sorted { $0.date > $1.date }
        }
    }

    private func effectiveReply(for review: MerchantReviewRecord) -> String? {
        guard let savedReply = replyDrafts[review.id] else { return review.reply }
        return savedReply.isEmpty ? nil : savedReply
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    summary
                    filters
                    LazyVStack(spacing: 10) {
                        ForEach(filteredReviews) { review in
                            reviewCard(review)
                                .onAppear {
                                    if hasMoreReviews, review.id == filteredReviews.last?.id { onLoadMoreReviews?() }
                                }
                        }
                        if isLoadingMoreReviews {
                            ProgressView()
                                .tint(Color.mossPrimaryGreen)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 18)
            }
        }
        .background(Color.mossBackground.ignoresSafeArea())
        // 처음 보이는 필터(미답변)에 맞춰 서버에서 다시 받는다
        .task { onChangeFilter?(serverFilter(for: selectedFilter)) }
        .alert("리뷰 검색", isPresented: $isShowingSearch) {
            TextField("리뷰 내용으로 검색", text: $searchInput)
            Button("검색") { searchQuery = searchInput }
            if !searchQuery.isEmpty {
                Button("검색 초기화", role: .destructive) {
                    searchInput = ""
                    searchQuery = ""
                }
            }
            Button("취소", role: .cancel) { searchInput = searchQuery }
        } message: {
            Text("리뷰 내용과 답글에서 찾아요.")
        }
    }

    private var header: some View {
        HStack {
            Color.clear.frame(width: 40, height: 40)
            Spacer()
            Text("리뷰 관리")
                .font(.system(size: 16, weight: .heavy))
                .foregroundStyle(Color.mossTextPrimary)
            Spacer()
            Button { isShowingSearch = true } label: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Color.mossPrimaryGreen)
                    .frame(width: 40, height: 40)
            }
            .accessibilityLabel("리뷰 검색")
        }
        .padding(.horizontal, 20)
        .frame(height: 60)
    }

    private var summary: some View {
        HStack {
            Text(searchQuery.isEmpty ? "전체 \(totalCount ?? serverReviews?.count ?? 127)개" : "'\(searchQuery)' 검색 결과 \(searchedReviews.count)개")
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Color.mossTextPrimary)
            Spacer()
            Menu {
                ForEach(["최신순", "오래된순", "별점 높은순", "별점 낮은순"], id: \.self) { option in
                    Button(option) { sortOrder = option }
                }
            } label: {
                Label(sortOrder, systemImage: "chevron.down")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.mossPrimaryGreen)
            }
        }
    }

    private var filters: some View {
        HStack(spacing: 4) {
            filterButton("전체")
            filterButton("미답변")
            filterButton("답변완료")
        }
        .padding(4)
        .background(Color(hex: 0xEFECE6), in: RoundedRectangle(cornerRadius: 12))
    }

    /// 서버 개수가 있으면 붙이고, 샘플 화면이면 샘플 숫자를 보여준다
    private func filterTitle(_ label: String) -> String {
        guard serverReviews != nil else {
            let sample = ["전체": 127, "미답변": 3, "답변완료": 124]
            return "\(label) \(sample[label] ?? 0)"
        }
        switch label {
        case "전체":
            return totalCount.map { "전체 \($0)" } ?? label
        case "미답변":
            return unansweredCount.map { "미답변 \($0)" } ?? label
        default:
            guard let totalCount, let unansweredCount else { return label }
            return "답변완료 \(max(totalCount - unansweredCount, 0))"
        }
    }

    private func serverFilter(for label: String) -> BusinessReviewFilter {
        switch label {
        case "미답변": .unanswered
        case "답변완료": .answered
        default: .all
        }
    }

    private func filterButton(_ label: String) -> some View {
        let isSelected = selectedFilter == label
        return Button {
            selectedFilter = label
            onChangeFilter?(serverFilter(for: label))
        } label: {
            Text(filterTitle(label))
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(isSelected ? Color.white : Color.mossBrandSage)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(isSelected ? Color.mossDarkAction : .clear, in: RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func reviewCard(_ review: MerchantReviewRecord) -> some View {
        Button {
            onSelectReview(MerchantReviewRecord(
                id: review.id,
                author: review.author,
                date: review.date,
                rating: review.rating,
                body: review.body,
                hasPhoto: review.hasPhoto,
                reply: effectiveReply(for: review)
            ))
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(review.author)
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(Color.mossTextPrimary)
                            .lineLimit(1)
                        Text(review.date)
                            .font(.system(size: 10))
                            .foregroundStyle(Color.mossTextMuted)
                    }
                    Spacer()
                    Label(review.rating, systemImage: "star")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(Color.mossWarning)
                }

                HStack(spacing: 10) {
                    Text(review.body)
                        .font(.system(size: review.hasPhoto ? 13 : 12))
                        .foregroundStyle(Color.mossBrandSage)
                        .lineSpacing(3)
                        .lineLimit(review.hasPhoto ? 4 : 2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if review.hasPhoto {
                        Image("MerchantReviewPhoto")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 58, height: 58)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }

                HStack {
                    Text(effectiveReply(for: review) == nil ? "미답변" : "답변 완료")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(effectiveReply(for: review) == nil ? Color(hex: 0x7A4E1B) : Color.mossPrimaryGreen)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(effectiveReply(for: review) == nil ? Color(hex: 0xFFF8ED) : Color.mossSageSoft, in: RoundedRectangle(cornerRadius: 8))
                    Spacer()
                    Text(effectiveReply(for: review) == nil ? "답변하기" : "답변 보기")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(Color.mossPrimaryGreen)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 16))
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(review.author), 별점 \(review.rating), \(review.reply == nil ? "미답변" : "답변 완료")")
    }
}
