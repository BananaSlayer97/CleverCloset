import AppIntents
import SwiftUI

struct ShowRecommendationIntent: AppIntent {
    static var title: LocalizedStringResource = "查看穿搭推荐"
    static var description = IntentDescription("获取 CleverCloset 为您提供的今日智能穿搭推荐。")

    // Defines how Siri asks the user if there are missing parameters (none here)
    static var parameterSummary: some ParameterSummary {
        Summary("获取今日穿搭预测")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        // Here we could hypothetically trigger the Dashboard ViewModel or DeepLink
        // The AppIntent can perform background fetches.
        
        let dialog = IntentDialog("为您准备好了！请前往 CleverCloset 查看今天的最佳穿搭。")
        return .result(dialog: dialog)
    }
}
