//
//  StyleEvolutionView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import Charts

struct StyleEvolutionView: View {
    let trendData: [StyleTrendPoint]
    
    @State private var selectedDimension: StyleDimension? = nil
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SectionHeader("风格进化曲线", icon: "chart.line.uptrend.xyaxis")
            
            Text("看看你是如何打磨出现在的审美风格的。")
                .font(AppFonts.caption())
                .foregroundColor(.secondary)
            
            Chart {
                ForEach(trendData) { point in
                    LineMark(
                        x: .value("月份", point.date, unit: .month),
                        y: .value("分值", point.value)
                    )
                    .foregroundStyle(by: .value("维度", point.dimension.rawValue))
                    .interpolationMethod(.catmullRom)
                    
                    AreaMark(
                        x: .value("月份", point.date, unit: .month),
                        y: .value("分值", point.value)
                    )
                    .foregroundStyle(by: .value("维度", point.dimension.rawValue))
                    .opacity(0.1)
                }
                
                if selectedDimension != nil {
                    RuleMark(x: .value("当前", Date())) // 只是示例，实际可用 RuleMark 标注关键点
                        .annotation(position: .top) {
                            Text("观察期")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                }
            }
            .frame(height: 300)
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { value in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.month(.abbreviated))
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisGridLine()
                    AxisValueLabel()
                }
            }
            .chartForegroundStyleScale([
                StyleDimension.minimalist.rawValue: Color.gray,
                StyleDimension.professional.rawValue: Color.blue,
                StyleDimension.casual.rawValue: Color.green,
                StyleDimension.sporty.rawValue: Color.orange,
                StyleDimension.elegant.rawValue: Color.purple
            ])
            .chartLegend(position: .bottom, spacing: 20)
            
            // 维度筛选器 (微动效)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(StyleDimension.allCases) { dim in
                        Button {
                            // 联动效果
                        } label: {
                            HStack(spacing: 6) {
                                Circle().fill(dimColor(dim)).frame(width: 8, height: 8)
                                Text(dim.rawValue)
                                    .font(AppFonts.caption(12))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.primary.opacity(0.05))
                            .cornerRadius(12)
                        }
                        .buttonStyle(.plain)
                        .ccHoverEffect()
                    }
                }
            }
        }
        .padding(24)
        .liquidGlassBackground(radius: 24)
        .floatingEffect()
    }
    
    private func dimColor(_ dim: StyleDimension) -> Color {
        switch dim {
        case .minimalist: return .gray
        case .professional: return .blue
        case .casual: return .green
        case .sporty: return .orange
        case .elegant: return .purple
        }
    }
}
