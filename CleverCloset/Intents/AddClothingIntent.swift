import AppIntents
import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct AddClothingIntent: AppIntent {
    static var title: LocalizedStringResource = "添加衣物"
    static var description = IntentDescription("快速将一件新衣服添加到 CleverCloset 你的智能衣橱中。")

    @Parameter(title: "服饰图片", description: "拍摄或选择一张新衣服的照片", supportedContentTypes: [.image])
    var clothingImage: IntentFile?
    
    @Parameter(title: "分类", description: "衣服的种类，例如上装、下装、外套等")
    var categoryLabel: String?
    
    static var parameterSummary: some ParameterSummary {
        Summary("添加一件新的\(\.$categoryLabel)到衣橱") {
            \.$clothingImage
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        // Logic to pre-fill an AddClothing model or simply launch the app directly into AddClothingView.
        // For a deep integration, we could extract the image and process it, but as a starting point,
        // we will launch the app and pass the data.
        
        let dialog = IntentDialog("我准备好为您添加这件新衣服了，正在打开 CleverCloset。")
        
        // This simulates saving it or passing it to the main app via a deeplink or AppGroup.
        // In a real-world scenario we'd use AppGroup shared storage to pass the `IntentFile` data.
        
        return .result(dialog: dialog)
    }
}
