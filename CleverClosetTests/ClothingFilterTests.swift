//
//  ClothingFilterTests.swift
//  CleverClosetTests
//
//  Created by CleverCloset on 2026/2/8.
//

import XCTest
@testable import CleverCloset

final class ClothingFilterTests: XCTestCase {
    
    var filter: ClothingFilter!
    
    override func setUp() {
        super.setUp()
        filter = ClothingFilter()
    }
    
    override func tearDown() {
        filter = nil
        super.tearDown()
    }
    
    // MARK: - 默认状态测试
    
    func testDefaultFilterHasNoPredicate() {
        // 默认状态下，没有任何筛选条件应该返回 nil（匹配所有）
        // 注意：如果有默认的快速筛选，这里可能需要调整
        filter.activeQuickFilter = .all
        filter.searchText = ""
        filter.selectedCategories = []
        filter.selectedSeasons = []
        filter.selectedColors = []
        
        // 当所有条件为空时，predicate 应该为 nil
        XCTAssertNil(filter.predicate, "默认筛选条件应返回 nil")
    }
    
    // MARK: - 快速筛选测试
    
    func testQuickFilterRecent() {
        filter.activeQuickFilter = .recent
        
        let predicate = filter.predicate
        XCTAssertNotNil(predicate, "最近添加筛选应生成谓词")
        
        // 验证谓词格式包含日期比较
        let predicateString = predicate?.predicateFormat ?? ""
        XCTAssertTrue(predicateString.contains("createdAt"), "应包含 createdAt 字段")
    }
    
    func testQuickFilterHighValue() {
        filter.activeQuickFilter = .highValue
        
        let predicate = filter.predicate
        XCTAssertNotNil(predicate, "高价值筛选应生成谓词")
        
        let predicateString = predicate?.predicateFormat ?? ""
        XCTAssertTrue(predicateString.contains("price"), "应包含 price 字段")
    }
    
    func testQuickFilterPopular() {
        filter.activeQuickFilter = .popular
        
        let predicate = filter.predicate
        XCTAssertNotNil(predicate, "热门单品筛选应生成谓词")
        
        let predicateString = predicate?.predicateFormat ?? ""
        XCTAssertTrue(predicateString.contains("wearCount"), "应包含 wearCount 字段")
    }
    
    // MARK: - 搜索测试
    
    func testSearchTextFilter() {
        filter.searchText = "Nike"
        
        let predicate = filter.predicate
        XCTAssertNotNil(predicate, "搜索关键词应生成谓词")
        
        let predicateString = predicate?.predicateFormat ?? ""
        XCTAssertTrue(
            predicateString.contains("CONTAINS") || predicateString.contains("contains"),
            "应使用 CONTAINS 操作符"
        )
    }
    
    func testEmptySearchTextDoesNotAddPredicate() {
        filter.searchText = ""
        filter.activeQuickFilter = .all
        
        // 空搜索不应添加额外谓词
        XCTAssertNil(filter.predicate, "空搜索不应生成谓词")
    }
    
    // MARK: - 类别筛选测试
    
    func testCategoryFilter() {
        filter.selectedCategories = ["top", "bottom"]
        
        let predicate = filter.predicate
        XCTAssertNotNil(predicate, "类别筛选应生成谓词")
        
        let predicateString = predicate?.predicateFormat ?? ""
        XCTAssertTrue(predicateString.contains("category"), "应包含 category 字段")
        XCTAssertTrue(predicateString.contains("IN"), "应使用 IN 操作符")
    }
    
    // MARK: - 季节筛选测试
    
    func testSeasonFilter() {
        filter.selectedSeasons = ["spring", "summer"]
        
        let predicate = filter.predicate
        XCTAssertNotNil(predicate, "季节筛选应生成谓词")
        
        let predicateString = predicate?.predicateFormat ?? ""
        XCTAssertTrue(predicateString.contains("season"), "应包含 season 字段")
    }
    
    // MARK: - 颜色筛选测试
    
    func testColorFilter() {
        filter.selectedColors = ["black", "white"]
        
        let predicate = filter.predicate
        XCTAssertNotNil(predicate, "颜色筛选应生成谓词")
        
        let predicateString = predicate?.predicateFormat ?? ""
        XCTAssertTrue(
            predicateString.contains("colorsData") || predicateString.contains("colors"),
            "应包含颜色相关字段"
        )
    }
    
    // MARK: - 组合筛选测试
    
    func testCombinedFilters() {
        filter.searchText = "Adidas"
        filter.selectedCategories = ["shoes"]
        filter.selectedSeasons = ["spring"]
        
        let predicate = filter.predicate
        XCTAssertNotNil(predicate, "组合筛选应生成谓词")
        
        // 组合筛选应使用 AND 连接
        let predicateString = predicate?.predicateFormat ?? ""
        XCTAssertTrue(predicateString.contains("AND"), "组合筛选应使用 AND 连接")
    }
    
    // MARK: - 排序测试
    
    func testSortOptionDateDesc() {
        filter.sortOption = .dateDesc
        
        let descriptor = filter.sortDescriptor
        XCTAssertEqual(descriptor.keyPath, \ClothingItem.createdAt)
        XCTAssertEqual(descriptor.order, .reverse, "最新添加应降序排列")
    }
    
    func testSortOptionWearCountDesc() {
        filter.sortOption = .wearCountDesc
        
        let descriptor = filter.sortDescriptor
        XCTAssertEqual(descriptor.keyPath, \ClothingItem.wearCount)
        XCTAssertEqual(descriptor.order, .reverse, "穿得最多应降序排列")
    }
    
    func testSortOptionPriceAsc() {
        filter.sortOption = .priceAsc
        
        let descriptor = filter.sortDescriptor
        XCTAssertEqual(descriptor.keyPath, \ClothingItem.price)
        XCTAssertEqual(descriptor.order, .forward, "价格最低应升序排列")
    }
}
