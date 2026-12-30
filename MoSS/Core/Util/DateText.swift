import Foundation

/// 서버 날짜 문자열("2026-11-11", "2026-11-11T12:00:00")을 화면 표기로 바꾼다.
enum DateText {
    private static let serverFormats = [
        "yyyy-MM-dd'T'HH:mm:ss.SSSSSS",
        "yyyy-MM-dd'T'HH:mm:ss.SSS",
        "yyyy-MM-dd'T'HH:mm:ss",
        "yyyy-MM-dd"
    ]

    private static let parsers: [DateFormatter] = serverFormats.map { format in
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "Asia/Seoul")
        formatter.dateFormat = format
        return formatter
    }

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.timeZone = TimeZone(identifier: "Asia/Seoul")
        formatter.dateFormat = "yyyy.MM.dd"
        return formatter
    }()

    private static let requestFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "Asia/Seoul")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static func date(from serverText: String?) -> Date? {
        guard let serverText, !serverText.isEmpty else { return nil }
        // 서버가 타임존(Z, +09:00)을 붙여 보내는 경우도 처리
        if let date = ISO8601DateFormatter().date(from: serverText) {
            return date
        }
        for parser in parsers {
            if let date = parser.date(from: serverText) {
                return date
            }
        }
        return nil
    }

    /// "2026.11.11"
    static func day(from serverText: String?) -> String {
        guard let date = date(from: serverText) else { return serverText ?? "" }
        return dayFormatter.string(from: date)
    }

    /// 요청 바디용 "2026-11-11"
    static func requestDay(from date: Date) -> String {
        requestFormatter.string(from: date)
    }
}
