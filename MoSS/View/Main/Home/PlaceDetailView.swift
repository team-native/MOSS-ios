import SwiftUI

struct PlaceDetailView: View {
    let place: Place
    @Binding var savedPlaceIDs: Set<String>
    let onBack: () -> Void
    let onShowReviews: () -> Void
    let onWriteReview: () -> Void
    let onReport: () -> Void
    var detail: PlaceDetailDTO? = nil
    var events: [PlaceEventDTO] = []
    var recentReviews: [PlaceReview] = []
    var reviewCount: Int? = nil

    @State private var isShowingFavoriteUndo = false

    private var isFavorite: Bool { savedPlaceIDs.contains(place.id) }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                heroCover
                details
                    .background(Color.mossSurface, in: UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24))
                    .padding(.top, -24)
            }
            .padding(.bottom, 20)
        }
        .background(Color.mossBackground.ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .overlay(alignment: .bottom) {
            if isShowingFavoriteUndo {
                favoriteUndoToast
                    .padding(.horizontal, 42)
                    .padding(.bottom, 12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .task(id: isShowingFavoriteUndo) {
            guard isShowingFavoriteUndo else { return }
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isShowingFavoriteUndo = false
                }
            }
        }
    }

    private var favoriteUndoToast: some View {
        HStack(spacing: 10) {
            Image(systemName: "heart.slash")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
            Text("찜 목록에서 삭제했어요.")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer(minLength: 4)
            Button("되돌리기") {
                withAnimation(.easeInOut(duration: 0.2)) {
                    savedPlaceIDs.insert(place.id)
                    isShowingFavoriteUndo = false
                }
            }
            .font(.system(size: 12, weight: .heavy))
            .foregroundStyle(Color.mossSageTint)
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
        .background(Color.mossTextPrimary, in: RoundedRectangle(cornerRadius: 12))
        .shadow(color: Color.mossTextPrimary.opacity(0.15), radius: 16, y: 6)
    }

    private var heroCover: some View {
        ZStack(alignment: .top) {
            Image("PlaceDetailHero")
                .resizable()
                .scaledToFill()
                .frame(height: 244)
                .frame(maxWidth: .infinity)
                .clipped()
                .overlay(Color.mossTextPrimary.opacity(0.12))
                .accessibilityLabel("장소 대표 이미지")

            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(Color.mossTextPrimary.opacity(0.45), in: Circle())
                }
                .accessibilityLabel("뒤로가기")
                Spacer()
                ShareLink(item: "\(place.name) · \(place.address)") {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(Color.mossTextPrimary.opacity(0.45), in: Circle())
                }
                .accessibilityLabel("장소 공유")
            }
            .padding(.horizontal, 20)
            .padding(.top, 58)
        }
        .frame(height: 244)
        .clipped()
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .center, spacing: 8) {
                    Text(place.name)
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(Color.mossTextPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    Text(place.noiseLevel)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color.mossDeepGreen)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.mossSageTint, in: RoundedRectangle(cornerRadius: 6))
                }
                Text(place.address)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.mossBrandSage)
                    .lineLimit(1)
            }

            quickStats
            amenitiesSection
            eventSection
            actionButtons
            reviewsPreview
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .padding(.bottom, 18)
    }

    private var quickStats: some View {
        HStack(spacing: 0) {
            stat(title: "시간당 요금", value: "₩\(place.hourlyPrice.formatted())")
            stat(title: "학교와의 거리", value: place.distance.isEmpty ? "-" : place.distance, valueColor: .mossPrimaryGreen)
            stat(title: "운영 시간", value: detail?.operatingHours ?? "-")
            stat(title: "평균 별점", value: "★ \(place.rating)", valueColor: .mossWarning)
        }
        .padding(.vertical, 11)
        .background(Color.mossBackground, in: RoundedRectangle(cornerRadius: 12))
    }

    private func stat(title: String, value: String, valueColor: Color = .mossTextPrimary) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 9))
                .foregroundStyle(Color.mossTextMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(value)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
    }

    private var amenitiesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("구비 시설")
            ViewThatFits(in: .horizontal) {
                amenityChips(facilityTitles)
                amenityChips(Array(facilityTitles.prefix(3)))
            }
        }
    }

    private func amenityChips(_ titles: [String]) -> some View {
        HStack(spacing: 6) {
            ForEach(titles, id: \.self) { title in
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.mossPrimaryGreen)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 7)
                    .background(Color.mossSageSoft, in: RoundedRectangle(cornerRadius: 8))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
    }

    private var facilityTitles: [String] {
        let titles = detail?.facilityTitles ?? []
        return titles.isEmpty ? ["등록된 시설 정보 없음"] : titles
    }

    private var eventSubtitle: String {
        guard let event = events.first else { return "새 이벤트가 등록되면 이곳에 표시돼요." }
        let period = "~\(DateText.day(from: event.endDate))"
        guard let content = event.content, !content.isEmpty else { return period }
        return "\(content) (\(period))"
    }

    private var eventSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionTitle("진행 중인 이벤트 / 공지")
            HStack(spacing: 10) {
                Image(systemName: "ticket.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.mossWarning)
                VStack(alignment: .leading, spacing: 3) {
                    Text(events.first?.title ?? "진행 중인 이벤트가 없어요")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color(hex: 0x7A4E1B))
                    Text(eventSubtitle)
                        .font(.system(size: 10))
                        .foregroundStyle(Color(hex: 0x9E6E34))
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .background(Color(hex: 0xFFF9F0), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private var actionButtons: some View {
        HStack(spacing: 8) {
            Button(action: onWriteReview) {
                Label("리뷰 작성", systemImage: "pencil")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(Color.mossPrimaryGreen, in: RoundedRectangle(cornerRadius: 12))
            }
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    if isFavorite {
                        savedPlaceIDs.remove(place.id)
                        isShowingFavoriteUndo = true
                    } else {
                        savedPlaceIDs.insert(place.id)
                        isShowingFavoriteUndo = false
                    }
                }
            } label: {
                Label(isFavorite ? "찜" : "찜 해제됨", systemImage: isFavorite ? "heart" : "heart.slash")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(isFavorite ? Color.mossPrimaryGreen : Color.mossTextMuted)
                    .frame(height: 44)
                    .padding(.horizontal, 10)
                    .background(
                        isFavorite ? Color.mossSageSoft : Color.mossBackground,
                        in: RoundedRectangle(cornerRadius: 12)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isFavorite ? Color.mossPrimaryGreen : Color.mossLine, lineWidth: 1)
                    }
            }
            .accessibilityLabel(isFavorite ? "찜 해제" : "장소 찜하기")
            Button(action: onReport) {
                Image(systemName: "flag")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(Color.mossTextMuted)
                    .frame(width: 36, height: 44)
            }
            .accessibilityLabel("장소 신고")
        }
    }

    private var reviewsPreview: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                sectionTitle("최근 리뷰 (\(reviewCount ?? recentReviews.count)개)")
                Spacer()
                Button("전체 보기", action: onShowReviews)
                    .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.mossPrimaryGreen)
            }
            if recentReviews.isEmpty {
                Text("아직 작성된 리뷰가 없어요.\n방문한 경험을 첫 리뷰로 남겨보세요.")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.mossTextMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ForEach(recentReviews.prefix(2)) { review in
                    reviewCard(name: review.author, rating: review.rating, body: review.body)
                }
            }
        }
    }

    private func reviewCard(name: String, rating: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(name)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.mossTextPrimary)
                    .lineLimit(1)
                Spacer()
                Label(rating, systemImage: "star.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.mossWarning)
            }
            Text(body)
                .font(.system(size: 11))
                .foregroundStyle(Color.mossBrandSage)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.mossBackground, in: RoundedRectangle(cornerRadius: 12))
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 14, weight: .heavy))
            .foregroundStyle(Color.mossTextPrimary)
    }

}
