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
    
    func getCurrentWeather(latitude: Double = 39.9042, longitude: Double = 116.4074) async throws -> WeatherInfo {
        guard let apiKey = KeychainManager.shared.weatherAPIKey, !apiKey.isEmpty else {
            // 如果没有配置 API Key,返回模拟数据
            return simulateWeather()
        }
        
        var components = URLComponents(string: baseURL)!
        components.queryItems = [
            URLQueryItem(name: "lat", value: String(latitude)),
            URLQueryItem(name: "lon", value: String(longitude)),
            URLQueryItem(name: "appid", value: apiKey),
            URLQueryItem(name: "units", value: "metric"), // 摄氏度
            URLQueryItem(name: "lang", value: "zh_cn")
        ]
        
        guard let url = components.url else {
            throw WeatherError.invalidURL
        }
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw WeatherError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw WeatherError.httpError(httpResponse.statusCode)
        }
        
        let weatherResponse = try JSONDecoder().decode(OpenWeatherMapResponse.self, from: data)
        return weatherResponse.toWeatherInfo()
    }
    
    // MARK: - 模拟天气 (无 API Key 时使用)
    
    private func simulateWeather() -> WeatherInfo {
        let month = Calendar.current.component(.month, from: Date())
        
        let temperature: Double
        let condition: WeatherCondition
        
        switch month {
        case 12, 1, 2:
            temperature = Double.random(in: -5...8)
            condition = Bool.random() ? .cloudy : .snowy
        case 3, 4, 5:
            temperature = Double.random(in: 12...22)
            condition = Bool.random() ? .sunny : .cloudy
        case 6, 7, 8:
            temperature = Double.random(in: 25...35)
            condition = Bool.random() ? .sunny : .rainy
        default:
            temperature = Double.random(in: 10...20)
            condition = .cloudy
        }
        
        return WeatherInfo(
            temperature: temperature,
            condition: condition,
            humidity: Double.random(in: 40...80)
        )
    }
}

// MARK: - 错误类型

enum WeatherError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(Int)
    case decodingError
    
    var errorDescription: String? {
        switch self {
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
    let main: Main
    let weather: [Weather]
    
    struct Main: Codable {
        let temp: Double
        let humidity: Double
    }
    
    struct Weather: Codable {
        let main: String
        let description: String
    }
    
    func toWeatherInfo() -> WeatherInfo {
        let condition: WeatherCondition
        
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
            temperature: main.temp,
            condition: condition,
            humidity: main.humidity
        )
    }
}
