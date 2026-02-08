//
//  ImageManagerTests.swift
//  CleverClosetTests
//
//  Created by CleverCloset on 2026/2/8.
//

import XCTest
import AppKit
@testable import CleverCloset

final class ImageManagerTests: XCTestCase {
    
    var imageManager: ImageManager!
    var savedImagePath: String?
    
    override func setUp() {
        super.setUp()
        imageManager = ImageManager.shared
    }
    
    override func tearDown() {
        // 清理测试创建的图片
        if let path = savedImagePath {
            imageManager.deleteImage(relativePath: path)
        }
        savedImagePath = nil
        super.tearDown()
    }
    
    // MARK: - 目录测试
    
    func testImageDirectoryExists() {
        let directory = imageManager.imageDirectory
        XCTAssertTrue(FileManager.default.fileExists(atPath: directory.path), "图片目录应该存在")
    }
    
    func testImageDirectoryIsInApplicationSupport() {
        let directory = imageManager.imageDirectory
        XCTAssertTrue(directory.path.contains("Application Support"), "图片目录应在 Application Support 内")
        XCTAssertTrue(directory.path.contains("CleverCloset"), "图片目录应在应用专属目录内")
    }
    
    // MARK: - 保存测试
    
    func testSaveImageReturnsFileName() {
        // 创建一个测试图片
        let testImage = createTestImage(size: NSSize(width: 100, height: 100), color: .red)
        
        let fileName = imageManager.saveImage(testImage)
        savedImagePath = fileName  // 记录以便清理
        
        XCTAssertNotNil(fileName, "保存图片应返回文件名")
        XCTAssertTrue(fileName?.hasSuffix(".jpg") == true, "文件名应以 .jpg 结尾")
    }
    
    func testSavedImageCanBeLoaded() {
        let testImage = createTestImage(size: NSSize(width: 100, height: 100), color: .blue)
        
        guard let fileName = imageManager.saveImage(testImage) else {
            XCTFail("保存图片失败")
            return
        }
        savedImagePath = fileName
        
        let loadedImage = imageManager.loadImage(relativePath: fileName)
        XCTAssertNotNil(loadedImage, "应能加载已保存的图片")
    }
    
    func testSavedImageHasCorrectSize() {
        let originalSize = NSSize(width: 200, height: 150)
        let testImage = createTestImage(size: originalSize, color: .green)
        
        guard let fileName = imageManager.saveImage(testImage) else {
            XCTFail("保存图片失败")
            return
        }
        savedImagePath = fileName
        
        guard let loadedImage = imageManager.loadImage(relativePath: fileName) else {
            XCTFail("加载图片失败")
            return
        }
        
        // JPEG 压缩可能略微改变尺寸，使用近似比较
        XCTAssertEqual(loadedImage.size.width, originalSize.width, accuracy: 1.0)
        XCTAssertEqual(loadedImage.size.height, originalSize.height, accuracy: 1.0)
    }
    
    // MARK: - 加载测试
    
    func testLoadNonExistentImageReturnsNil() {
        let result = imageManager.loadImage(relativePath: "non_existent_file.jpg")
        XCTAssertNil(result, "加载不存在的图片应返回 nil")
    }
    
    func testImageURLGeneration() {
        let fileName = "test_image.jpg"
        let url = imageManager.imageURL(for: fileName)
        
        XCTAssertTrue(url.path.hasSuffix(fileName), "URL 应以文件名结尾")
        XCTAssertTrue(url.path.contains("ClothingImages"), "URL 应包含图片目录名")
    }
    
    // MARK: - 删除测试
    
    func testDeleteImageRemovesFile() {
        let testImage = createTestImage(size: NSSize(width: 50, height: 50), color: .yellow)
        
        guard let fileName = imageManager.saveImage(testImage) else {
            XCTFail("保存图片失败")
            return
        }
        
        // 确认文件存在
        let url = imageManager.imageURL(for: fileName)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path), "保存后文件应存在")
        
        // 删除文件
        imageManager.deleteImage(relativePath: fileName)
        
        // 确认文件已删除
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path), "删除后文件不应存在")
    }
    
    func testDeleteNonExistentImageDoesNotCrash() {
        // 删除不存在的文件不应崩溃
        imageManager.deleteImage(relativePath: "non_existent_file.jpg")
        // 如果没有崩溃，测试通过
    }
    
    // MARK: - 辅助方法
    
    private func createTestImage(size: NSSize, color: NSColor) -> NSImage {
        let image = NSImage(size: size)
        image.lockFocus()
        color.drawSwatch(in: NSRect(origin: .zero, size: size))
        image.unlockFocus()
        return image
    }
}
