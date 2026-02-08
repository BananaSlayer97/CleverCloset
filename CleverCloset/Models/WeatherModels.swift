//
//  WeatherModels.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import Foundation

struct WeatherInfo: Codable {
    let cityName: String
    let temperature: Double
    let condition: WeatherCondition
    let humidity: Double
    let feelsLike: Double
    let pressure: Int
    let visibility: Int
    let windSpeed: Double
    let windDeg: Int
    
    enum WeatherCondition: String, CaseIterable, Codable {
        case sunny = "晴天", cloudy = "多云", rainy = "下雨", snowy = "下雪", windy = "刮风"
        var icon: String {
            switch self {
            case .sunny: return "sun.max.fill"
            case .cloudy: return "cloud.fill"
            case .rainy: return "cloud.rain.fill"
            case .snowy: return "snowflake"
            case .windy: return "wind"
            }
        }
    }
}
