import SwiftUI

/// 알림 종류. 서버 type 값이 명세에 없어 이름에 들어간 단어로 구분한다.
enum MerchantNotificationKind {
    case report, review, event, verification, other

    /// 서버 알림 type 값으로 구분한다. 목록에 없는 새 값은 이름에 든 단어로 짐작한다.
    init(type: String) {
        let value = type.uppercased()
        switch value {
        case "REVIEW_REPORT_RESULT", "REVIEW_MODERATION_NOTICE":
            self = .review
        case "PLACE_EVENT_APPROVED", "PLACE_EVENT_REJECTED":
            self = .event
        case "BUSINESS_VERIFICATION_APPROVED", "BUSINESS_VERIFICATION_NEEDS_SUPPLEMENT", "BUSINESS_VERIFICATION_REJECTED":
            self = .verification
        case "STUDY_SPOT_REPORT_RESULT":
            self = .report
        default:
            self = Self.guess(from: value)
        }
    }

    /// REVIEW_REPORT처럼 두 단어가 함께 들어갈 수 있어 리뷰를 제보보다 먼저 본다
    private static func guess(from value: String) -> MerchantNotificationKind {
        if value.contains("REVIEW") || value.contains("REPLY") {
            return .review
        } else if value.contains("REPORT") || value.contains("INFO_ERROR") {
            return .report
        } else if value.contains("EVENT") {
            return .event
        } else if value.contains("VERIFICATION") || value.contains("BUSINESS") {
            return .verification
        } else {
            return .other
        }
    }

    var icon: String {
        switch self {
        case .report: "exclamationmark.triangle"
        case .review: "text.bubble"
        case .event: "clock"
        case .verification: "checkmark"
        case .other: "bell"
        }
    }

    var tint: Color {
        switch self {
        case .report: .mossWarning
        case .review, .verification: .mossPrimaryGreen
        case .event: .mossInfo
        case .other: .mossBrandSage
        }
    }

    var background: Color {
        switch self {
        case .report: Color(hex: 0xFFF6EA)
        case .event: Color(hex: 0xEAF1F4)
        default: .mossSageSoft
        }
    }
}

struct MerchantNotificationListView: View {
    let onBack: () -> Void
    /// 알림을 누르면 종류에 맞는 화면으로 이동한다
    let onSelect: (MerchantNotificationKind) -> Void
    /// 읽음 상태가 바뀌면 홈의 종 표시를 다시 불러오도록 알린다
    var onReadStateChanged: () -> Void = {}

    @StateObject private var viewModel = NotificationListViewModel()

    private var todayNotifications: [NotificationDTO] {
        viewModel.notifications.filter { NotificationDateText.isToday($0.createdAt) }
    }

    private var earlierNotifications: [NotificationDTO] {
        viewModel.notifications.filter { !NotificationDateText.isToday($0.createdAt) }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    if viewModel.unreadCount > 0 {
                        unreadBanner
                    }
                    if viewModel.notifications.isEmpty {
                        if viewModel.hasLoaded { emptyState }
                    } else {
                        if !todayNotifications.isEmpty {
                            section(title: "오늘", items: todayNotifications)
                        }
                        if !earlierNotifications.isEmpty {
                            section(title: "이전 알림", items: earlierNotifications)
                        }
                    }
                    if viewModel.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .refreshable { await viewModel.load() }
        }
        .background(Color.mossBackground.ignoresSafeArea())
        .task { await viewModel.load() }
        .alert("알림", isPresented: Binding(
            get: { viewModel.alertMessage != nil },
            set: { if !$0 { viewModel.alertMessage = nil } }
        )) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(viewModel.alertMessage ?? "")
        }
    }

    private var header: some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.mossTextPrimary)
                    .frame(width: 76, height: 40, alignment: .leading)
            }
            .accessibilityLabel("사업자 홈으로 돌아가기")
            Spacer()
            Text("알림")
                .font(.system(size: 16, weight: .heavy))
                .foregroundStyle(Color.mossTextPrimary)
            Spacer()
            Button {
                Task {
                    await viewModel.markAllAsRead()
                    onReadStateChanged()
                }
            } label: {
                Text("모두 읽음")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(viewModel.unreadCount > 0 ? Color.mossPrimaryGreen : Color.mossTextMuted)
                    .frame(width: 76, height: 40, alignment: .trailing)
            }
            .disabled(viewModel.unreadCount == 0)
        }
        .padding(.horizontal, 20)
        .frame(height: 60)
    }

    private var unreadBanner: some View {
        HStack(spacing: 10) {
            Text("읽지 않은 알림")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.mossTextPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("\(viewModel.unreadCount)개")
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Color.mossPrimaryGreen, in: Capsule())
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.mossSageSoft, in: RoundedRectangle(cornerRadius: 12))
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "bell.slash")
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(Color.mossTextMuted)
            Text("아직 받은 알림이 없어요")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color.mossTextPrimary)
            Text("새 리뷰나 제보가 오면 여기에서 알려드릴게요.")
                .font(.system(size: 12))
                .foregroundStyle(Color.mossBrandSage)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
    }

    private func section(title: String, items: [NotificationDTO]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Color.mossTextPrimary)
            VStack(spacing: 0) {
                ForEach(items) { item in
                    row(item)
                    if item.id != items.last?.id {
                        Rectangle().fill(Color.mossLine).frame(height: 1)
                            .padding(.horizontal, 16)
                    }
                }
            }
            .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.mossLine, lineWidth: 1))
        }
    }

    private func row(_ item: NotificationDTO) -> some View {
        let kind = MerchantNotificationKind(type: item.type)
        let isRead = viewModel.isRead(item)
        return Button {
            Task {
                await viewModel.markAsRead(item)
                onReadStateChanged()
                onSelect(kind)
            }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: kind.icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(kind.tint)
                    .frame(width: 36, height: 36)
                    .background(kind.background, in: RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.system(size: 14, weight: isRead ? .bold : .heavy))
                        .foregroundStyle(Color.mossTextPrimary)
                    Text(item.message)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.mossBrandSage)
                        .lineSpacing(2)
                        .multilineTextAlignment(.leading)
                    Text(NotificationDateText.text(for: item.createdAt))
                        .font(.system(size: 11))
                        .foregroundStyle(Color.mossTextMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !isRead {
                    Circle()
                        .fill(Color.mossError)
                        .frame(width: 7, height: 7)
                        .padding(.top, 6)
                        .accessibilityLabel("읽지 않음")
                }
            }
            .padding(14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onAppear {
            if item.id == viewModel.notifications.last?.id {
                Task { await viewModel.loadMore() }
            }
        }
    }
}

/// 알림 시각 표시: "오늘 · 오후 3:05", "어제 · 오후 6:00", "9월 28일 · 오전 10:35"
enum NotificationDateText {
    static func date(from text: String?) -> Date? {
        guard let text, !text.isEmpty else { return nil }
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = isoFormatter.date(from: text) { return date }
        isoFormatter.formatOptions = [.withInternetDateTime]
        if let date = isoFormatter.date(from: text) { return date }
        // 시간대가 없는 LocalDateTime 형식 (예: 2026-12-31T15:05:00.123)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        for format in ["yyyy-MM-dd'T'HH:mm:ss.SSSSSS", "yyyy-MM-dd'T'HH:mm:ss.SSS", "yyyy-MM-dd'T'HH:mm:ss"] {
            formatter.dateFormat = format
            if let date = formatter.date(from: text) { return date }
        }
        return nil
    }

    static func isToday(_ text: String?) -> Bool {
        guard let date = date(from: text) else { return false }
        return Calendar.current.isDateInToday(date)
    }

    static func text(for text: String?) -> String {
        guard let date = date(from: text) else { return "" }
        let calendar = Calendar.current
        let timeFormatter = DateFormatter()
        timeFormatter.locale = Locale(identifier: "ko_KR")
        timeFormatter.dateFormat = "a h:mm"
        let time = timeFormatter.string(from: date)
        if calendar.isDateInToday(date) { return "오늘 · \(time)" }
        if calendar.isDateInYesterday(date) { return "어제 · \(time)" }
        let dayFormatter = DateFormatter()
        dayFormatter.locale = Locale(identifier: "ko_KR")
        dayFormatter.dateFormat = calendar.isDate(date, equalTo: Date(), toGranularity: .year) ? "M월 d일" : "yyyy년 M월 d일"
        return "\(dayFormatter.string(from: date)) · \(time)"
    }
}

#Preview {
    MerchantNotificationListView(onBack: {}, onSelect: { _ in })
}
