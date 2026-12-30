import Foundation

/// 명세에서 같은 ID가 API마다 string 또는 number로 내려와서 둘 다 String으로 받는다.
/// (예: 매장 정보의 placeId는 string, 대시보드의 placeId는 number)
@propertyWrapper
struct FlexibleID: Codable, Hashable {
    var wrappedValue: String

    init(wrappedValue: String) {
        self.wrappedValue = wrappedValue
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let text = try? container.decode(String.self) {
            wrappedValue = text
        } else if let number = try? container.decode(Int.self) {
            wrappedValue = String(number)
        } else {
            throw DecodingError.typeMismatch(
                String.self,
                .init(codingPath: decoder.codingPath, debugDescription: "ID는 문자열 또는 숫자여야 합니다.")
            )
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(wrappedValue)
    }
}

/// null이 올 수 있는 ID용
@propertyWrapper
struct FlexibleOptionalID: Codable, Hashable {
    var wrappedValue: String?

    init(wrappedValue: String?) {
        self.wrappedValue = wrappedValue
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            wrappedValue = nil
        } else if let text = try? container.decode(String.self) {
            wrappedValue = text
        } else if let number = try? container.decode(Int.self) {
            wrappedValue = String(number)
        } else {
            wrappedValue = nil
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(wrappedValue)
    }
}

extension KeyedDecodingContainer {
    /// 응답에 키 자체가 없을 때도 nil로 처리한다.
    func decode(_ type: FlexibleOptionalID.Type, forKey key: Key) throws -> FlexibleOptionalID {
        try decodeIfPresent(type, forKey: key) ?? FlexibleOptionalID(wrappedValue: nil)
    }
}
