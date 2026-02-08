//
//  ErrorHandlerTests.swift
//  CleverClosetTests
//
//  Created by CleverCloset on 2026/2/8.
//

import XCTest
@testable import CleverCloset

final class ErrorHandlerTests: XCTestCase {
    
    var handler: ErrorHandler!
    
    override func setUp() {
        super.setUp()
        handler = ErrorHandler.shared
        handler.currentError = nil
        handler.showErrorAlert = false
    }
    
    // MARK: - 错误包装测试
    
    func testAppErrorHasDescription() {
        let error = AppError.coreDataSaveFailed(NSError(domain: "test", code: 1))
        XCTAssertNotNil(error.errorDescription, "AppError 应有错误描述")
        XCTAssertTrue(error.errorDescription?.contains("保存") == true)
    }
    
    func testAppErrorHasRecoverySuggestion() {
        let error = AppError.networkUnavailable
        XCTAssertNotNil(error.recoverySuggestion, "AppError 应有恢复建议")
        XCTAssertTrue(error.recoverySuggestion?.contains("网络") == true)
    }
    
    // MARK: - 严重程度测试
    
    func testCoreDataErrorIsCritical() {
        let error = AppError.coreDataSaveFailed(NSError(domain: "test", code: 1))
        XCTAssertEqual(error.severity, .critical)
    }
    
    func testNetworkErrorIsWarning() {
        let error = AppError.networkUnavailable
        XCTAssertEqual(error.severity, .warning)
    }
    
    func testImageErrorIsModerate() {
        let error = AppError.imageLoadFailed("/path/to/image.jpg")
        XCTAssertEqual(error.severity, .moderate)
    }
    
    func testInvalidInputIsInfo() {
        let error = AppError.invalidInput("测试输入")
        XCTAssertEqual(error.severity, .info)
    }
    
    // MARK: - 处理流程测试
    
    func testCriticalErrorTriggersAlert() {
        let error = AppError.coreDataSaveFailed(NSError(domain: "test", code: 1))
        handler.handle(error, context: "测试")
        
        XCTAssertTrue(handler.showErrorAlert, "严重错误应触发 Alert")
        XCTAssertNotNil(handler.currentError)
    }
    
    func testHandleSaveErrorUsesCorrectType() {
        let originalError = NSError(domain: "CoreData", code: 1, userInfo: nil)
        handler.handleSaveError(originalError, context: "测试保存")
        
        XCTAssertTrue(handler.showErrorAlert, "保存错误应触发 Alert")
    }
    
    // MARK: - 错误类型完整性测试
    
    func testAllErrorTypesHaveDescriptions() {
        let errors: [AppError] = [
            .coreDataSaveFailed(NSError(domain: "", code: 0)),
            .coreDataFetchFailed(NSError(domain: "", code: 0)),
            .imageLoadFailed("test.jpg"),
            .imageSaveFailed(NSError(domain: "", code: 0)),
            .imageDeleteFailed(NSError(domain: "", code: 0)),
            .networkUnavailable,
            .aiServiceFailed("测试"),
            .invalidInput("测试"),
            .unknown(NSError(domain: "", code: 0))
        ]
        
        for error in errors {
            XCTAssertNotNil(error.errorDescription, "\(error) 应有错误描述")
            XCTAssertNotNil(error.recoverySuggestion, "\(error) 应有恢复建议")
        }
    }
}
