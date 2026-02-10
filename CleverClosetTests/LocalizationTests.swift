import XCTest
@testable import CleverCloset

final class LocalizationTests: XCTestCase {
    
    func testLocalizationKeysMatch() throws {
        let enStrings = try getLocalizationKeys(for: "en")
        let zhStrings = try getLocalizationKeys(for: "zh-Hans")
        
        XCTAssertFalse(enStrings.isEmpty, "English strings should not be empty")
        XCTAssertFalse(zhStrings.isEmpty, "Simplified Chinese strings should not be empty")
        
        let missingInZh = enStrings.subtracting(zhStrings)
        let missingInEn = zhStrings.subtracting(enStrings)
        
        XCTAssertTrue(missingInZh.isEmpty, "Keys missing in zh-Hans: \(missingInZh)")
        XCTAssertTrue(missingInEn.isEmpty, "Keys missing in en: \(missingInEn)")
    }
    
    private func getLocalizationKeys(for language: String) throws -> Set<String> {
        guard let path = Bundle.main.path(forResource: "Localizable", ofType: "strings", inDirectory: nil, forLocalization: language) else {
            // In a real project, we might need a better way to find the bundle if it's not the main one during tests
            // For this environment, we will look for the file in the project structure
            let projectDir = "/Users/liuya/SwiftProject/CleverCloset/CleverCloset/Resources"
            let filePath = "\(projectDir)/\(language).lproj/Localizable.strings"
            let content = try String(contentsOfFile: filePath, encoding: .utf16)
            return parseKeys(from: content)
        }
        
        let content = try String(contentsOfFile: path, encoding: .utf16)
        return parseKeys(from: content)
    }
    
    private func parseKeys(from content: String) -> Set<String> {
        var keys = Set<String>()
        let lines = content.components(separatedBy: .newlines)
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.hasPrefix("//") || trimmed.hasPrefix("/*") {
                continue
            }
            
            if let firstQuote = trimmed.firstIndex(of: "\""),
               let secondQuote = trimmed[trimmed.index(after: firstQuote)...].firstIndex(of: "\"") {
                let key = String(trimmed[trimmed.index(after: firstQuote)..<secondQuote])
                keys.insert(key)
            }
        }
        return keys
    }
}
