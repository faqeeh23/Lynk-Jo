// lib/features/merchant/widgets/sentiment_dashboard_widget.dart
// AI-powered Sentiment Analysis Dashboard for merchant reviews

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../presentation/providers/merchant_repository_provider.dart';

final sentimentStatsProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, storeId) async {
  final result =
      await ref.read(merchantRepositoryProvider).getSentimentStats(storeId);
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

class SentimentDashboardWidget extends ConsumerWidget {
  final String storeId;
  const SentimentDashboardWidget({super.key, required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(sentimentStatsProvider(storeId));

    return statsAsync.when(
      loading: () => _buildContainer(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: const CircularProgressIndicator(
              color: AppColors.primary500,
              strokeWidth: 2,
            ),
          ),
        ),
      ),
      error: (e, st) {
        if (kDebugMode) {
          debugPrint(
            'SentimentDashboardWidget: sentiment-stats failed for storeId=$storeId: $e',
          );
          debugPrintStack(stackTrace: st);
        }
        return _buildContainer(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 8.w),
            child: Row(
              textDirection: TextDirection.rtl,
              children: [
                Icon(
                  Icons.sentiment_dissatisfied_outlined,
                  size: 20,
                  color: Colors.grey[600],
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    'تعذر تحميل بيانات تحليل المشاعر. اسحب للتحديث لإعادة المحاولة.',
                    textAlign: TextAlign.right,
                    style: GoogleFonts.cairo(
                      fontSize: 12.sp,
                      color: const Color(0xFF64748B),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      data: (data) {
        final totalReviews = data['total_reviews'] ?? 0;
        final totalAnalyzed = data['total_analyzed'] ?? 0;

        if (totalReviews == 0) return const SizedBox.shrink();

        final counts = data['sentiment_counts'] ?? {};
        final positive = (counts['positive'] ?? 0).toInt();
        final negative = (counts['negative'] ?? 0).toInt();
        final neutral = (counts['neutral'] ?? 0).toInt();

        final percentages = data['sentiment_percentages'] ?? {};
        final positivePct = (percentages['positive'] ?? 0).toDouble();
        final negativePct = (percentages['negative'] ?? 0).toDouble();
        final neutralPct = (percentages['neutral'] ?? 0).toDouble();

        return _buildContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'تحليل مشاعر التقييمات',
                    style: GoogleFonts.cairo(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Container(
                    padding: EdgeInsets.all(6.w),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF8B5CF6), Color(0xFFA78BFA)],
                      ),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: const Icon(Icons.psychology,
                        size: 18, color: Colors.white),
                  ),
                ],
              ),

              SizedBox(height: 4.h),
              Text(
                'تحليل ذكاء اصطناعي لآراء العملاء',
                style: GoogleFonts.cairo(
                  fontSize: 11.sp,
                  color: Colors.grey,
                ),
              ),

              SizedBox(height: 16.h),

              // Chart + Legend
              Row(
                children: [
                  // Legend
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _buildLegendItem(
                          'إيجابي',
                          positive,
                          positivePct,
                          const Color(0xFF10B981),
                          '😊',
                        ),
                        SizedBox(height: 8.h),
                        _buildLegendItem(
                          'محايد',
                          neutral,
                          neutralPct,
                          const Color(0xFF94A3B8),
                          '😐',
                        ),
                        SizedBox(height: 8.h),
                        _buildLegendItem(
                          'سلبي',
                          negative,
                          negativePct,
                          const Color(0xFFEF4444),
                          '😞',
                        ),
                      ],
                    ),
                  ),

                  SizedBox(width: 16.w),

                  // Pie Chart
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: totalAnalyzed > 0
                        ? PieChart(
                            PieChartData(
                              sections: [
                                PieChartSectionData(
                                  value: positivePct > 0 ? positivePct : 0.1,
                                  color: const Color(0xFF10B981),
                                  title: positivePct > 0
                                      ? '${positivePct.toInt()}%'
                                      : '',
                                  titleStyle: GoogleFonts.cairo(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  radius: 35,
                                ),
                                PieChartSectionData(
                                  value: neutralPct > 0 ? neutralPct : 0.1,
                                  color: const Color(0xFF94A3B8),
                                  title: neutralPct > 0
                                      ? '${neutralPct.toInt()}%'
                                      : '',
                                  titleStyle: GoogleFonts.cairo(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  radius: 35,
                                ),
                                PieChartSectionData(
                                  value: negativePct > 0 ? negativePct : 0.1,
                                  color: const Color(0xFFEF4444),
                                  title: negativePct > 0
                                      ? '${negativePct.toInt()}%'
                                      : '',
                                  titleStyle: GoogleFonts.cairo(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  radius: 35,
                                ),
                              ],
                              centerSpaceRadius: 22,
                              sectionsSpace: 2,
                            ),
                          )
                        : Center(
                            child: Text(
                              'لا يوجد\nتحليل',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(
                                fontSize: 12.sp,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                  ),
                ],
              ),

              SizedBox(height: 12.h),

              // Footer
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$totalAnalyzed من أصل $totalReviews تقييم تم تحليلها',
                      style: GoogleFonts.cairo(
                        fontSize: 11.sp,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    SizedBox(width: 4.w),
                    const Icon(Icons.auto_awesome,
                        size: 14, color: Color(0xFF8B5CF6)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContainer({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildLegendItem(
    String label,
    int count,
    double pct,
    Color color,
    String emoji,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          '$count',
          style: GoogleFonts.cairo(
            fontSize: 13.sp,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1E293B),
          ),
        ),
        SizedBox(width: 6.w),
        Expanded(
          child: Text(
            '$emoji $label',
            textAlign: TextAlign.end,
            style: GoogleFonts.cairo(
              fontSize: 13.sp,
              color: const Color(0xFF475569),
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3.r),
          ),
        ),
      ],
    );
  }
}
