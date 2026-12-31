import Foundation

/// 서버 enum NoiseLevel { QUIET, NORMAL, TALK }
enum NoiseLevel: String, Codable, CaseIterable {
    case quiet = "QUIET"
    case normal = "NORMAL"
    case talk = "TALK"

    var title: String {
        switch self {
        case .quiet: return "매우 조용"
        case .normal: return "보통"
        case .talk: return "대화 가능"
        }
    }

    init?(serverValue: String?) {
        guard let serverValue, let level = NoiseLevel(rawValue: serverValue.uppercased()) else { return nil }
        self = level
    }

    /// 화면에서 쓰는 여러 표현("매우 조용해요", "조용함", "적당히 보통이에요" 등)을 서버 값으로 바꾼다.
    init(displayText: String) {
        if displayText.contains("조용") {
            self = .quiet
        } else if displayText.contains("보통") {
            self = .normal
        } else {
            self = .talk
        }
    }
}

/// 장소 유형. 서버 값은 STUDY_CAFE·CAFE·LIBRARY·OTHER이고, 모르는 값은 그대로 보여준다.
enum PlaceTypeText {
    static func title(for serverValue: String?) -> String {
        switch serverValue?.uppercased() {
        case "STUDY_CAFE": return "스터디카페"
        case "CAFE": return "카페"
        case "LIBRARY": return "도서관"
        case "STUDY_ROOM": return "스터디룸"
        case "READING_ROOM": return "독서실"
        case "OTHER": return "기타"
        case let value?: return value
        case nil: return ""
        }
    }
}

/// 서버 enum AgeRestriction
enum AgeRestriction: String, Codable, CaseIterable {
    case allAges = "ALL_AGES"
    case highSchoolAndAbove = "HIGH_SCHOOL_AND_ABOVE"
    case adultOnly = "ADULT_ONLY"

    var title: String {
        switch self {
        case .allAges: return "전체 이용가"
        case .highSchoolAndAbove: return "고등학생 이상"
        case .adultOnly: return "성인 전용"
        }
    }
}

/// 서버 enum Facility (검색 필터·매장 정보 수정에 사용)
enum Facility: String, Codable, CaseIterable {
    case outlets = "OUTLETS"
    case wifi = "WIFI"
    case outsideFood = "OUTSIDE_FOOD"
    case studyRoom = "STUDY_ROOM"
    case printer = "PRINTER"
    case locker = "LOCKER"
    case parking = "PARKING"
    case beverages = "BEVERAGES"
    case laptop = "LAPTOP"
    case callRoom = "CALL_ROOM"

    var title: String {
        switch self {
        case .outlets: return "콘센트"
        case .wifi: return "와이파이"
        case .outsideFood: return "외부음식 가능"
        case .studyRoom: return "스터디룸"
        case .printer: return "프린터"
        case .locker: return "사물함"
        case .parking: return "주차 가능"
        case .beverages: return "음료 제공"
        case .laptop: return "노트북 가능"
        case .callRoom: return "통화룸"
        }
    }

    /// 화면의 편의시설 문구("콘센트 많음", "노트북 타이핑 가능" 등)를 서버 값으로 바꾼다.
    init?(displayText: String) {
        switch displayText {
        case let text where text.contains("콘센트"): self = .outlets
        case let text where text.contains("와이파이"): self = .wifi
        case let text where text.contains("외부음식"): self = .outsideFood
        case let text where text.contains("스터디룸"): self = .studyRoom
        case let text where text.contains("프린터"): self = .printer
        case let text where text.contains("사물함"): self = .locker
        case let text where text.contains("주차"): self = .parking
        case let text where text.contains("음료"): self = .beverages
        case let text where text.contains("노트북"): self = .laptop
        case let text where text.contains("통화"): self = .callRoom
        default: return nil
        }
    }
}

/// 검색 정렬 (서버 sort 파라미터)
enum PlaceSearchSort: String {
    case distance = "DISTANCE"
    case priceAsc = "PRICE_ASC"
    case quiet = "QUIET"

    init(displayText: String) {
        switch displayText {
        case "가격 낮은순": self = .priceAsc
        case "조용한순": self = .quiet
        default: self = .distance
        }
    }
}
