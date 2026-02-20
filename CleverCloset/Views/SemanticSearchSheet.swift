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
        L10n.SemanticSearch.suggestion1,
        L10n.SemanticSearch.suggestion2,
        L10n.SemanticSearch.suggestion3,
        L10n.SemanticSearch.suggestion4,
        L10n.SemanticSearch.suggestion5,
        L10n.SemanticSearch.suggestion6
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
                            .symbolEffect(.pulse, isActive: true)
                        Text(L10n.SemanticSearch.title)
                            .font(AppFonts.headline(20))
                    }
                    Text(L10n.SemanticSearch.subtitle)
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
            ScrollView {
                VStack(spacing: 24) {
                    ZStack(alignment: .trailing) {
                        TextField(L10n.SemanticSearch.placeholder, text: $query)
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
                                .hapticFeedback(.selection)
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
                            .hapticFeedback(.light)
                        }
                    }
                    
                    // Suggestions
                    VStack(alignment: .leading, spacing: 16) {
                        Text(L10n.SemanticSearch.suggestionsTitle)
                            .font(AppFonts.caption(13))
                            .foregroundColor(.secondary)
                        
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))], alignment: .leading, spacing: 10) {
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
                    
                    // Tip
                    HStack(spacing: 12) {
                        Image(systemName: "lightbulb.stars.fill")
                            .foregroundColor(.yellow)
                        Text(L10n.SemanticSearch.tip)
                            .font(AppFonts.caption(12))
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.yellow.opacity(0.05))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.yellow.opacity(0.2), lineWidth: 1))
                    )
                }
                .padding(24)
            }
        }
        #if os(macOS)
        .frame(width: 520, height: 500)
        #else
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        #endif
        .liquidGlassBackground(radius: 24, atmosphereTint: isAnalyzing ? Color.blue.opacity(0.1) : .clear)
        .hueRotation(.degrees(backgroundHue))
        .onAppear {
            isFocused = true
        }
        .onChange(of: isAnalyzing) { _, newValue in
            if newValue {
                withAnimation(.easeInOut(duration: 1.5)) {
                    backgroundHue = 90 // Just a gentle shift, not infinite spin
                }
            } else {
                withAnimation(.easeInOut(duration: 1.0)) {
                    backgroundHue = 0
                }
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
            ThemeManager.shared.showToast(L10n.SemanticSearch.resultToast(result.hasFilters ? "Filter" : "Keyword"), type: .info)
        }
    }
}
