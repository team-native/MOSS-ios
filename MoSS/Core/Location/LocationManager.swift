import CoreLocation
import Foundation

struct Coordinate: Equatable {
    let latitude: Double
    let longitude: Double

    /// 위치 권한이 없을 때 쓰는 기본 좌표 (광주 북구)
    static let fallback = Coordinate(latitude: 35.1745, longitude: 126.9120)
}

/// 주변 장소·찜 목록·검색 거리 계산에 쓸 현재 위치를 제공한다.
@MainActor
final class LocationManager: NSObject, ObservableObject {
    static let shared = LocationManager()

    @Published private(set) var coordinate: Coordinate?
    @Published private(set) var authorizationStatus: CLAuthorizationStatus

    private let manager = CLLocationManager()
    private var continuations: [CheckedContinuation<Coordinate, Never>] = []

    override init() {
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    var isAuthorized: Bool {
        authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
    }

    func requestPermission() {
        if authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
    }

    /// 현재 위치를 한 번 가져온다. 권한이 없거나 실패하면 기본 좌표를 돌려준다.
    func currentCoordinate() async -> Coordinate {
        if let coordinate { return coordinate }
        guard authorizationStatus != .denied, authorizationStatus != .restricted else { return .fallback }

        return await withCheckedContinuation { continuation in
            continuations.append(continuation)
            if authorizationStatus == .notDetermined {
                manager.requestWhenInUseAuthorization()
            } else {
                manager.requestLocation()
            }
        }
    }

    private func finish(with coordinate: Coordinate) {
        let waiting = continuations
        continuations.removeAll()
        waiting.forEach { $0.resume(returning: coordinate) }
    }
}

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            authorizationStatus = status
            switch status {
            case .authorizedWhenInUse, .authorizedAlways:
                if !continuations.isEmpty { self.manager.requestLocation() }
            case .denied, .restricted:
                finish(with: .fallback)
            default:
                break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        let coordinate = Coordinate(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
        Task { @MainActor in
            self.coordinate = coordinate
            finish(with: coordinate)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            finish(with: coordinate ?? .fallback)
        }
    }
}
