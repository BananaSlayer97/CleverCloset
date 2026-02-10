//
//  LocationManager.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = LocationManager()
    
    private let locationManager = CLLocationManager()
    
    @Published var location: CLLocation?
    @Published var city: String?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyKilometer
    }
    
    func requestPermission() {
        // 由于 Info.plist 中配置的是 When In Use 权限，这里统一请求 When In Use
        // macOS 上即使是 requestWhenInUseAuthorization 也需要 Info.plist 对应配置
        locationManager.requestWhenInUseAuthorization()
        
        // 检查当前状态，如果已授权则直接请求定位
        let status = locationManager.authorizationStatus
        
        #if os(macOS)
        let isAuthorized = (status == .authorizedAlways)
        #else
        let isAuthorized = (status == .authorizedAlways || status == .authorizedWhenInUse)
        #endif
        
        if isAuthorized {
            requestLocation()
        }
    }
    
    func requestLocation() {
        #if os(macOS)
        locationManager.startUpdatingLocation()
        #else
        locationManager.requestLocation()
        #endif
    }
    
    // MARK: - CLLocationManagerDelegate
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        print("位置权限状态变更: \(authorizationStatus.rawValue)")
        
        // 检查是否已授权 (通用逻辑：只要不是未决定、被拒绝或受限，即视为已授权)
        let isAuthorized = manager.authorizationStatus != .notDetermined &&
                           manager.authorizationStatus != .denied &&
                           manager.authorizationStatus != .restricted
        
        if isAuthorized {
            requestLocation()
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        print("定位成功: \(location.coordinate.latitude), \(location.coordinate.longitude)")
        self.location = location
        
        #if os(macOS)
        locationManager.stopUpdatingLocation()
        #endif
        
        // 反向地理编码获取城市名
        Task {
            let geocoder = CLGeocoder()
            do {
                let placemarks = try await geocoder.reverseGeocodeLocation(location)
                if let city = placemarks.first?.locality {
                    print("定位城市: \(city)")
                    await MainActor.run {
                        self.city = city
                    }
                }
            } catch {
                print("地理编码失败: \(error.localizedDescription)")
            }
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("定位失败: \(error.localizedDescription)")
    }
}
