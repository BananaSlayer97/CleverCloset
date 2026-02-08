//
//  WeatherService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation

/// OpenWeatherMap 天气服务
class WeatherService {
    static let shared = WeatherService()
    
    private init() {}
    
    private let baseURL = "https://api.openweathermap.org/data/2.5/weather"
    
    // MARK: - 获取当前天气
    
    // MARK: - 缓存处理
    
    private let cacheKey = "cached_weather_info"
    private let cacheTimeKey = "cached_weather_time"
    private let cacheExpiration: TimeInterval = 6 * 60 * 60 // 6 小时缓存
    
    func getCurrentWeather(latitude: Double? = nil, longitude: Double? = nil) async throws -> WeatherInfo {
        let lat = latitude ?? 39.9042
        let lon = longitude ?? 116.4074
        
        // 1. 检查缓存
        let cacheKey = "cached_weather_\(lat)_\(lon)"
        if let cachedData = UserDefaults.standard.data(forKey: cacheKey),
           let cachedTime = UserDefaults.standard.object(forKey: cacheTimeKey) as? Date,
           Date().timeIntervalSince(cachedTime) < cacheExpiration {
            
            if let decodedInfo = try? JSONDecoder().decode(WeatherInfo.self, from: cachedData) {
                print("天气服务: 使用缓存数据 (\(decodedInfo.temperature)°C)")
                return decodedInfo
            }
        }
        
        // 2. 检查 API Key
        guard let apiKey = KeychainManager.shared.weatherAPIKey, !apiKey.isEmpty else {
            throw WeatherError.missingAPIKey
        }
        
        var components = URLComponents(string: baseURL)!
        components.queryItems = [
            URLQueryItem(name: "lat", value: String(lat)),
            URLQueryItem(name: "lon", value: String(lon)),
            URLQueryItem(name: "appid", value: apiKey),
            URLQueryItem(name: "units", value: "metric"), // 摄氏度
            URLQueryItem(name: "lang", value: "zh_cn")
        ]
        
        guard let url = components.url else {
            throw WeatherError.invalidURL
        }
        
        print("天气服务: 正在请求 \(url.absoluteString)...")
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            print("天气服务: 无效的 HTTP 响应")
            throw WeatherError.invalidResponse
        }
        
        print("天气服务: 收到响应 [\(httpResponse.statusCode)]")
        
        if httpResponse.statusCode != 200 {
            if let errorMsg = String(data: data, encoding: .utf8) {
                print("天气服务: 错误详情: \(errorMsg)")
            }
            throw WeatherError.httpError(httpResponse.statusCode)
        }
        
        do {
            let weatherResponse = try JSONDecoder().decode(OpenWeatherMapResponse.self, from: data)
            let info = weatherResponse.toWeatherInfo()
            print("天气服务: 数据解析成功: \(info.temperature)°C, \(info.condition.rawValue)")
            
            // 3. 保存缓存
            if let encodedData = try? JSONEncoder().encode(info) {
                UserDefaults.standard.set(encodedData, forKey: cacheKey)
                UserDefaults.standard.set(Date(), forKey: cacheTimeKey)
            }
            
            return info
        } catch {
            print("天气服务: 解析失败: \(error.localizedDescription)")
            throw WeatherError.decodingError
        }
    }
}

// MARK: - 错误类型

enum WeatherError: Error, LocalizedError {
    case missingAPIKey
    case invalidURL
    case invalidResponse
    case httpError(Int)
    case decodingError
    
    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "未配置 Weather API Key"
        case .invalidURL:
            return "无效的 URL"
        case .invalidResponse:
            return "无效的响应"
        case .httpError(let code):
            return "HTTP 错误: \(code)"
        case .decodingError:
            return "数据解析失败"
        }
    }
}

// MARK: - OpenWeatherMap API 响应模型

private struct OpenWeatherMapResponse: Codable {
    let name: String
    let main: Main
    let weather: [Weather]
    let visibility: Int
    let wind: Wind
    
    struct Main: Codable {
        let temp: Double
        let humidity: Double
        let feels_like: Double
        let pressure: Int
    }
    
    struct Wind: Codable {
        let speed: Double
        let deg: Int
    }
    
    struct Weather: Codable {
        let main: String
        let description: String
    }
    
    func toWeatherInfo() -> WeatherInfo {
        let condition: WeatherInfo.WeatherCondition
        
        if let firstWeather = weather.first {
            switch firstWeather.main.lowercased() {
            case "clear":
                condition = .sunny
            case "clouds":
                condition = .cloudy
            case "rain", "drizzle":
                condition = .rainy
            case "snow":
                condition = .snowy
            case "wind":
                condition = .windy
            default:
                condition = .cloudy
            }
        } else {
            condition = .cloudy
        }
        
        return WeatherInfo(
            cityName: name,
            temperature: main.temp,
            condition: condition,
            humidity: main.humidity,
            feelsLike: main.feels_like,
            pressure: main.pressure,
            visibility: visibility,
            windSpeed: wind.speed,
            windDeg: wind.deg
        )
    }
}
