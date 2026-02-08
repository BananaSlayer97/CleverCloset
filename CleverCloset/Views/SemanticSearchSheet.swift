//
//  SemanticSearchSheet.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI

struct SemanticSearchSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var query: String
    var onSearch: (SemanticFilterResult) -> Void
    
    @State private var isAnalyzing = false
    @State private var backgroundHue: Double = 0
    @FocusState private var isFocused: Bool
    
    private let suggestions = [
        "我想找黑色的上衣",
        "适合夏天的蓝色短裤",
        "找出那些很久没穿的衣服",
        "适合雨天的外套",
        "我想看丝绸材质的裙子",
        "找出高价值的商务装"
    ]
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .foregroundColor(AppColors.primary)
                            .font(.title3)
                        Text("智能语义搜索")
                            .font(AppFonts.headline(20))
                    }
                    Text("用自然语言描述你想找的衣服，AI 将自动筛选")
                        .font(AppFonts.caption())
                        .foregroundColor(.secondary)
                }
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.secondary)
                        .padding(8)
                        .background(Color.secondary.opacity(0.1))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(24)
            
            Divider().opacity(0.1)
            
            // Input Area
            VStack(spacing: 24) {
                ZStack(alignment: .trailing) {
                    TextField("输入查询，例如：'适合秋天的深色外套'", text: $query)
                        .textFieldStyle(.plain)
                        .font(AppFonts.body(16))
                        .padding(16)
                        .padding(.trailing, 45)
                        .background {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.primary.opacity(0.05))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(isFocused ? AppColors.primary.opacity(0.3) : Color.clear, lineWidth: 2)
                                        .blur(radius: isFocused ? 4 : 0)
                                )
                        }
                        .focused($isFocused)
                        .onSubmit {
                            handleSearch()
                        }
                    
                    if isAnalyzing {
                        ProgressView()
                            .scaleEffect(0.8)
                            .padding(.trailing, 16)
                            .hapticFeedback(.alignment)
                    } else {
                        Button {
                            handleSearch()
                        } label: {
                            Image(systemName: "arrow.right.circle.fill")
                                .font(.title2)
                                .foregroundColor(query.isEmpty ? .secondary : AppColors.primary)
                        }
                        .disabled(query.isEmpty)
                        .padding(.trailing, 12)
                        .buttonStyle(.plain)
                        .hapticFeedback(.generic)
                    }
                }
                
                // Suggestions
                VStack(alignment: .leading, spacing: 16) {
                    Text("💡 试试这些建议：")
                        .font(AppFonts.caption(13))
                        .foregroundColor(.secondary)
                    
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 200))], alignment: .leading, spacing: 10) {
                        ForEach(suggestions, id: \.self) { suggestion in
                            Button {
                                withAnimation {
                                    query = suggestion
                                }
                            } label: {
                                Text(suggestion)
                                    .font(AppFonts.caption(13))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color.primary.opacity(0.05))
                                    .cornerRadius(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(query == suggestion ? AppColors.primary : Color.clear, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                            .ccHoverEffect()
                        }
                    }
                }
            }
            .padding(24)
            
            Spacer()
            
            // Tip
            HStack(spacing: 12) {
                Image(systemName: "lightbulb.stars.fill")
                    .foregroundColor(.yellow)
                Text("AI 正在学习理解品牌、材质、颜色和场景的长句匹配。")
                    .font(AppFonts.caption(12))
                    .foregroundColor(.secondary)
                Spacer()
            }
            .padding(24)
            .background(Color.primary.opacity(0.02))
        }
        .frame(width: 520, height: 450)
        .liquidGlassBackground(radius: 24, atmosphereTint: isAnalyzing ? Color.blue.opacity(0.1) : .clear)
        .hueRotation(.degrees(backgroundHue))
        .onAppear {
            isFocused = true
        }
        .onChange(of: isAnalyzing) { _, newValue in
            if newValue {
                withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) {
                    backgroundHue = 360
                }
            } else {
                backgroundHue = 0
            }
        }
    }
    
    private func handleSearch() {
        guard !query.isEmpty else { return }
        
        withAnimation {
            isAnalyzing = true
        }
        
        // 模拟 AI 解析延迟
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            let result = SemanticSearchService.shared.parseQuery(query)
            onSearch(result)
            isAnalyzing = false
            dismiss()
            ThemeManager.shared.showToast("AI 建议：匹配到 \(result.hasFilters ? "具体维度" : "关键词") 筛选", type: .info)
        }
    }
}
