import Foundation

extension NetworkServiceProtocol {
    /// data가 반드시 있어야 하는 API에서 사용한다. data가 null이면 APIError.unknown
    func requestData<T: Decodable>(_ endpoint: Endpoint, as type: T.Type = T.self) async throws -> T {
        let response = try await request(endpoint, as: type)
        guard let data = response.data else {
            throw APIError.unknown
        }
        return data
    }

    /// data를 쓰지 않는 API(삭제 등)에서 사용한다.
    func requestVoid(_ endpoint: Endpoint) async throws {
        _ = try await request(endpoint, as: EmptyData.self)
    }
}
