import Foundation

// 사업자 매장 화면의 입력값(Draft)과 서버 매장 정보(BusinessPlaceDTO)를 서로 바꾼다.
// 매장 정보는 PUT 한 번에 모든 항목을 보내므로, 각 화면은 자기 항목만 바꾸고 나머지는 서버 값을 그대로 둔다.

// MARK: - 기본 정보

extension MerchantStoreInfoDraft {
    init(place: BusinessPlaceDTO) {
        self.init(
            name: place.name,
            category: PlaceTypeText.title(for: place.placeType),
            address: place.address,
            phone: place.contactNumber ?? "",
            introduction: place.description ?? ""
        )
    }

    func apply(to request: inout BusinessPlaceUpdateRequest) {
        request.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        request.address = address.trimmingCharacters(in: .whitespacesAndNewlines)
        request.contactNumber = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        request.description = introduction.trimmingCharacters(in: .whitespacesAndNewlines)
        // 화면 카테고리가 그대로면 서버의 원래 값을 유지한다 (명세에 값 목록이 없어 모르는 값을 덮어쓰지 않기 위해)
        if PlaceTypeText.title(for: request.placeType) != category {
            request.placeType = MerchantStoreMapping.placeType(for: category)
        }
    }
}

// MARK: - 운영 정보

extension MerchantOperationInfoDraft {
    init(place: BusinessPlaceDTO) {
        let hours = MerchantStoreMapping.parseHours(place.operatingHours)
        let sample = MerchantOperationInfoDraft.sample
        self.init(
            weekdayOpen: hours.first?.open ?? sample.weekdayOpen,
            weekdayClose: hours.first?.close ?? sample.weekdayClose,
            weekendOpen: hours.last?.open ?? sample.weekendOpen,
            weekendClose: hours.last?.close ?? sample.weekendClose,
            closedDays: MerchantStoreMapping.parseClosedDays(place.holidays),
            minimumHourlyPrice: place.minimumHourlyPrice,
            maximumHourlyPrice: place.maximumHourlyPrice,
            facilities: Set(place.facilities.compactMap(MerchantStoreMapping.operationFacilityTitle(for:)))
        )
    }

    func apply(to request: inout BusinessPlaceUpdateRequest) {
        request.operatingHours = MerchantStoreMapping.hoursText(
            weekday: (weekdayOpen, weekdayClose),
            weekend: (weekendOpen, weekendClose)
        )
        request.holidays = MerchantStoreMapping.closedDaysText(closedDays)
        request.minimumHourlyPrice = minimumHourlyPrice
        request.maximumHourlyPrice = maximumHourlyPrice

        // 운영 정보 화면이 다루는 시설만 바꾸고, 정책 화면이 다루는 시설(노트북 등)은 그대로 둔다
        let managed = Set(MerchantStoreMapping.operationFacilities.map(\.rawValue))
        let selected = facilities.compactMap(Facility.init(displayText:)).map(\.rawValue)
        request.facilities = MerchantStoreMapping.merge(request.facilities, removing: managed, adding: selected)
    }
}

// MARK: - 매장 정책

extension MerchantStorePolicyDraft {
    init(place: BusinessPlaceDTO) {
        let facilities = Set(place.facilities)
        let laptopAllowed = place.laptopAllowed ?? facilities.contains(Facility.laptop.rawValue)
        self.init(
            minimumAge: MerchantStoreMapping.minimumAgeText(for: place.ageRestriction),
            ageGroups: MerchantStoreMapping.ageGroupTitles(for: place.preferredAgeGroups),
            noiseLevel: NoiseLevel(serverValue: place.noiseLevel) == .quiet ? "매우 조용" : "보통",
            outlets: facilities.contains(Facility.outlets.rawValue) ? "좌석마다 있음" : "없음",
            wifi: facilities.contains(Facility.wifi.rawValue) ? "무료 제공" : "제공 안 함",
            calls: MerchantStoreMapping.callTitle(for: place.callAvailability),
            laptopUse: laptopAllowed ? "타이핑 가능" : "노트북 사용 불가"
        )
    }

    func apply(to request: inout BusinessPlaceUpdateRequest) {
        request.ageRestriction = MerchantStoreMapping.ageRestriction(forMinimumAge: Int(minimumAge) ?? 14).rawValue
        request.preferredAgeGroups = MerchantStoreMapping.ageGroupValues(for: ageGroups)
        request.noiseLevel = NoiseLevel(displayText: noiseLevel).rawValue
        request.callAvailability = MerchantStoreMapping.callAvailability(for: calls)

        var selected: [String] = []
        if outlets != "없음" { selected.append(Facility.outlets.rawValue) }
        if wifi != "제공 안 함" { selected.append(Facility.wifi.rawValue) }
        if laptopUse != "노트북 사용 불가" { selected.append(Facility.laptop.rawValue) }
        if calls.contains("전용 공간") { selected.append(Facility.callRoom.rawValue) }
        let managed = Set([Facility.outlets, .wifi, .laptop, .callRoom].map(\.rawValue))
        request.facilities = MerchantStoreMapping.merge(request.facilities, removing: managed, adding: selected)
    }
}

// MARK: - 메뉴

extension MerchantMenuItem {
    init(dto: ProductDTO) {
        self.init(
            id: dto.id,
            name: dto.name,
            price: dto.price,
            // 상품 사진 API가 없어 이용권·음료 기본 이미지로 보여준다
            photoName: dto.name.contains("이용권") ? "MerchantMenu4HourPass" : "MerchantMenuAmericano",
            isVisible: dto.status != .hidden,
            isSoldOut: dto.status == .soldOut
        )
    }

    func makeRequest(sortOrder: Int) -> ProductRequest {
        let status: ProductStatus
        if !isVisible {
            status = .hidden
        } else if isSoldOut {
            status = .soldOut
        } else {
            status = .visible
        }
        return ProductRequest(name: name, price: price, status: status, sortOrder: sortOrder)
    }
}

// MARK: - 변환 규칙

enum MerchantStoreMapping {
    static let operationFacilities: [Facility] = [.wifi, .outlets, .printer, .locker, .parking, .beverages]

    private static let weekdayTitles = ["월", "화", "수", "목", "금", "토", "일"]

    static func placeType(for category: String) -> String {
        switch category {
        case "스터디카페": return "STUDY_CAFE"
        case "카페": return "CAFE"
        case "도서관": return "LIBRARY"
        // 서버 placeType은 STUDY_CAFE·CAFE·LIBRARY·OTHER뿐이라 나머지는 모두 OTHER로 보낸다
        default: return "OTHER"
        }
    }

    /// 운영 정보 화면의 시설 문구로 바꾼다. 화면에 없는 시설이면 nil
    static func operationFacilityTitle(for serverValue: String) -> String? {
        switch Facility(rawValue: serverValue) {
        case .wifi: return "무료 와이파이"
        case .outlets: return "개인 콘센트"
        case .printer: return "프린터"
        case .locker: return "사물함"
        case .parking: return "주차 가능"
        case .beverages: return "음료 제공"
        default: return nil
        }
    }

    static func merge(_ current: [String], removing managed: Set<String>, adding selected: [String]) -> [String] {
        var result = current.filter { !managed.contains($0) }
        for value in selected where !result.contains(value) {
            result.append(value)
        }
        return result
    }

    // MARK: 운영 시간 ("평일 09:00-23:00, 주말 10:00-22:00")

    static func hoursText(weekday: (Date, Date), weekend: (Date, Date)) -> String {
        "평일 \(timeText(weekday.0))-\(timeText(weekday.1)), 주말 \(timeText(weekend.0))-\(timeText(weekend.1))"
    }

    /// 문자열에서 시:분 쌍을 차례로 읽는다. 첫 쌍은 평일, 마지막 쌍은 주말로 본다.
    static func parseHours(_ text: String?) -> [(open: Date, close: Date)] {
        guard let text,
              let regex = try? NSRegularExpression(pattern: "(\\d{1,2}):(\\d{2})") else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        let times: [Date] = regex.matches(in: text, range: range).compactMap { match in
            guard let hourRange = Range(match.range(at: 1), in: text),
                  let minuteRange = Range(match.range(at: 2), in: text),
                  let hour = Int(text[hourRange]),
                  let minute = Int(text[minuteRange]) else { return nil }
            return Calendar.current.date(from: DateComponents(hour: min(hour, 23), minute: minute))
        }
        return stride(from: 0, to: times.count - 1, by: 2).map { (times[$0], times[$0 + 1]) }
    }

    private static func timeText(_ date: Date) -> String {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", components.hour ?? 0, components.minute ?? 0)
    }

    // MARK: 휴무일 ("월, 수" / "연중무휴")

    static func closedDaysText(_ days: Set<Int>) -> String {
        guard !days.isEmpty else { return "연중무휴" }
        return days.sorted()
            .compactMap { (1...7).contains($0) ? weekdayTitles[$0 - 1] : nil }
            .joined(separator: ", ")
    }

    static func parseClosedDays(_ text: String?) -> Set<Int> {
        guard let text else { return [] }
        return Set(weekdayTitles.enumerated().compactMap { text.contains($0.element) ? $0.offset + 1 : nil })
    }

    // MARK: 연령

    static func ageRestriction(forMinimumAge age: Int) -> AgeRestriction {
        switch age {
        case 19...: return .adultOnly
        case 17...: return .highSchoolAndAbove
        default: return .allAges
        }
    }

    static func minimumAgeText(for serverValue: String) -> String {
        switch AgeRestriction(rawValue: serverValue) {
        case .adultOnly: return "19"
        case .highSchoolAndAbove: return "17"
        default: return "14"
        }
    }

    /// 선호 연령대는 명세에 값 목록이 없어 학년 값(MIDDLE·HIGH·UNIV)을 사용한다.
    // 서버 preferredAgeGroups 값. 회원 학년(Grade)과 값이 달라 따로 둔다.
    private static let middleSchool = "MIDDLE_SCHOOL"
    private static let highSchool = "HIGH_SCHOOL"
    private static let university = "UNIVERSITY"

    static func ageGroupValues(for titles: Set<String>) -> [String] {
        var values: [String] = []
        if titles.contains("중·고등학생") { values += [middleSchool, highSchool] }
        if titles.contains("대학생") { values.append(university) }
        return values
    }

    static func ageGroupTitles(for values: [String]) -> Set<String> {
        var titles: Set<String> = []
        if values.contains(middleSchool) || values.contains(highSchool) { titles.insert("중·고등학생") }
        if values.contains(university) { titles.insert("대학생") }
        return titles.isEmpty ? ["중·고등학생", "대학생"] : titles
    }

    // MARK: 통화

    static func callAvailability(for title: String) -> String {
        switch title {
        case "전용 공간만 가능": return "ROOM_ONLY"
        case "매장 내 가능": return "ALLOWED"
        default: return "NOT_ALLOWED"
        }
    }

    static func callTitle(for serverValue: String) -> String {
        switch serverValue {
        case "ROOM_ONLY": return "전용 공간만 가능"
        case "ALLOWED": return "매장 내 가능"
        default: return "통화 불가"
        }
    }
}
