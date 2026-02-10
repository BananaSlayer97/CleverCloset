//
//  ModelManager.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import Foundation

/// 管理 3D 模型文件的存储与检索
class ModelManager {
    static let shared = ModelManager()
    
    private init() {}
    
    /// 获取模型存储目录
    private var modelsDirectory: URL {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        let documentsDirectory = paths[0]
        let modelsDir = documentsDirectory.appendingPathComponent("Models")
        
        if !FileManager.default.fileExists(atPath: modelsDir.path) {
            try? FileManager.default.createDirectory(at: modelsDir, withIntermediateDirectories: true)
        }
        
        return modelsDir
    }
    
    /// 获取指定衣物的模型文件 URL
    func modelURL(for itemID: UUID) -> URL {
        return modelsDirectory.appendingPathComponent("\(itemID.uuidString).usdz")
    }
    
    /// 检查模型是否存在
    func modelExists(for itemID: UUID) -> Bool {
        let url = modelURL(for: itemID)
        return FileManager.default.fileExists(atPath: url.path)
    }
    
    /// 删除模型
    func deleteModel(for itemID: UUID) {
        let url = modelURL(for: itemID)
        try? FileManager.default.removeItem(at: url)
    }
    
    /// 获取所有模型大小 (用于清理缓存)
    func totalSize() -> Int64 {
        guard let files = try? FileManager.default.contentsOfDirectory(at: modelsDirectory, includingPropertiesForKeys: [.fileSizeKey]) else {
            return 0
        }
        
        return files.reduce(0) { total, url in
            let resources = try? url.resourceValues(forKeys: [.fileSizeKey])
            return total + Int64(resources?.fileSize ?? 0)
        }
    }
}
