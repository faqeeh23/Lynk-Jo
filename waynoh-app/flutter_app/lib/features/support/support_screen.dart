import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/lynk_theme_tokens.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/providers/support_provider.dart';

class SupportScreen extends ConsumerWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final faqsAsync = ref.watch(faqsProvider);
    final appInfoAsync = ref.watch(appInfoProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const HeroIcon(HeroIcons.arrowRight),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/');
              }
            },
          ),
          centerTitle: false,
          titleSpacing: 0,
          title: Text(
            "مركز المساعدة",
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
          ),
        ),
        body: ListView(
          padding: EdgeInsets.all(20.w),
          children: [
            // Header
            Container(
              padding: EdgeInsets.all(24.w),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary500, AppColors.primary700],
                ),
                borderRadius: BorderRadius.circular(24.r),
              ),
              child: Column(
                children: [
                  const HeroIcon(
                    HeroIcons.lifebuoy,
                    color: AppColors.textOnPrimary,
                    size: 48,
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    "كيف يمكننا مساعدتك؟",
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: AppColors.textOnPrimary,
                        ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    "نحن هنا لمساعدتك في أي وقت",
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textOnPrimary.withValues(alpha: 0.7),
                        ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 24.h),

            // FAQ Section
            Text(
              "الأسئلة الشائعة",
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            SizedBox(height: 12.h),

            faqsAsync.when(
              data: (faqs) {
                if (faqs.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(20.h),
                      child: Text("لا توجد أسئلة شائعة حالياً", style: GoogleFonts.cairo()),
                    ),
                  );
                }
                return Column(
                  children: faqs.map((faq) => _FAQItem(
                    question: faq.questionAr ?? faq.question,
                    answer: faq.answerAr ?? faq.answer,
                  )).toList(),
                );
              },
              loading: () => _buildShimmerFAQs(),
              error: (err, stack) => Center(
                child: Text(
                  "خطأ في تحميل الأسئلة الشائعة",
                  style: AppTextStyles.error(),
                ),
              ),
            ),

            SizedBox(height: 32.h),

            // Contact Section
            Text(
              "تواصل معنا",
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            SizedBox(height: 12.h),

            appInfoAsync.when(
              data: (info) {
                final email = info.supportEmail.isNotEmpty ? info.supportEmail : "support@lynkjo.com";
                final website = info.website.isNotEmpty ? info.website : "www.lynkjo.com";
                final whatsapp = info.whatsapp;

                return Column(
                  children: [
                    if (whatsapp != null && whatsapp.isNotEmpty) ...[
                      _ContactTile(
                        icon: HeroIcons.chatBubbleLeftRight,
                        title: "واتساب",
                        subtitle: whatsapp,
                        onTap: () => _launchUrl("https://wa.me/${whatsapp.replaceAll('+', '')}"),
                      ),
                      SizedBox(height: 8.h),
                    ],
                    _ContactTile(
                      icon: HeroIcons.envelope,
                      title: "البريد الإلكتروني",
                      subtitle: email,
                      onTap: () => _launchUrl("mailto:$email"),
                    ),
                    SizedBox(height: 8.h),
                    _ContactTile(
                      icon: HeroIcons.globeAlt,
                      title: "الموقع الإلكتروني",
                      subtitle: website,
                      onTap: () => _launchUrl(website.startsWith('http') ? website : "https://$website"),
                    ),
                  ],
                );
              },
              loading: () => _buildShimmerContacts(),
              error: (err, stack) => const SizedBox(),
            ),


            SizedBox(height: 48.h),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerFAQs() {
    return Builder(builder: (context) {
      final tokens = Theme.of(context).extension<LynkTokens>()!;
      return Column(
        children: List.generate(
          3,
          (index) => Shimmer.fromColors(
            baseColor: tokens.shimmerBase,
            highlightColor: tokens.shimmerHighlight,
            child: Container(
              margin: EdgeInsets.only(bottom: 8.h),
              height: 54.h,
              decoration: BoxDecoration(
                color: tokens.pageBackground,
                borderRadius: BorderRadius.circular(16.r),
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildShimmerContacts() {
    return Builder(builder: (context) {
      final tokens = Theme.of(context).extension<LynkTokens>()!;
      return Column(
        children: List.generate(
          2,
          (index) => Shimmer.fromColors(
            baseColor: tokens.shimmerBase,
            highlightColor: tokens.shimmerHighlight,
            child: Container(
              margin: EdgeInsets.only(bottom: 8.h),
              height: 72.h,
              decoration: BoxDecoration(
                color: tokens.pageBackground,
                borderRadius: BorderRadius.circular(16.r),
              ),
            ),
          ),
        ),
      );
    });
  }

  void _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}

class _FAQItem extends StatefulWidget {
  final String question;
  final String answer;

  const _FAQItem({required this.question, required this.answer});

  @override
  State<_FAQItem> createState() => _FAQItemState();
}

class _FAQItemState extends State<_FAQItem> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      decoration: BoxDecoration(
        color: AppColors.neutral50,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.neutral100),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
          childrenPadding:
              EdgeInsets.only(left: 16.w, right: 16.w, bottom: 16.h),
          onExpansionChanged: (v) => setState(() => _isExpanded = v),
          trailing: HeroIcon(
            _isExpanded ? HeroIcons.chevronUp : HeroIcons.chevronDown,
            size: 18,
            color: AppColors.neutral400,
          ),
          title: Text(
            widget.question,
            style: GoogleFonts.cairo(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral800,
            ),
          ),
          children: [
            Text(
              widget.answer,
              style: GoogleFonts.cairo(
                fontSize: 13.sp,
                color: AppColors.neutral600,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  final HeroIcons icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ContactTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      tileColor: AppColors.neutral50,
      leading: Container(
        padding: EdgeInsets.all(10.w),
        decoration: BoxDecoration(
          color: AppColors.primary50,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: HeroIcon(icon, size: 22, color: AppColors.primaryColor),
      ),
      title: Text(
        title,
        style: GoogleFonts.cairo(
          fontSize: 14.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.neutral800,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.cairo(
          fontSize: 13.sp,
          color: AppColors.neutral500,
        ),
      ),
      trailing: const HeroIcon(
        HeroIcons.chevronLeft,
        size: 18,
        color: AppColors.neutral400,
      ),
    );
  }
}
