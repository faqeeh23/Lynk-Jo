import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

// ══════════════════════════════════════════════════════════════════
// ABOUT US SCREEN
// ══════════════════════════════════════════════════════════════════

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _LegalPageScaffold(
      title: 'من نحن',
      icon: Icons.info_outline_rounded,
      children: [
        const _SectionTitle(title: 'عن لينك'),
        const _ParagraphText(
          text:
              'لينك هو تطبيق تسوّق إلكتروني أردني يهدف إلى ربط العملاء بأفضل المتاجر المحلية. '
              'نسعى لتقديم تجربة تسوّق سهلة وممتعة تدعم التجارة المحلية وتوصل المنتجات لباب بيتك.',
        ),
        SizedBox(height: 24.h),
        const _SectionTitle(title: 'رؤيتنا'),
        const _ParagraphText(
          text:
              'أن نكون المنصة الأولى للتسوّق المحلي في الأردن، نوفر لكل متجر فرصة الوصول '
              'لعملاء أكثر، ونوفر لكل عميل تجربة تسوّق مميزة.',
        ),
        SizedBox(height: 24.h),
        const _SectionTitle(title: 'تواصل معنا'),
        const _ParagraphText(
          text:
              'للاستفسارات والدعم يمكنك مراسلتنا على البريد الإلكتروني: support@lynk.app',
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// PRIVACY POLICY SCREEN
// ══════════════════════════════════════════════════════════════════

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _LegalPageScaffold(
      title: 'سياسة الخصوصية',
      icon: Icons.privacy_tip_outlined,
      children: [
        const _SectionTitle(title: 'جمع البيانات'),
        const _ParagraphText(
          text:
              'نقوم بجمع المعلومات الضرورية لتشغيل التطبيق، وتشمل مثلاً: الاسم، رقم الهاتف، '
              'البريد الإلكتروني، وعنوان التوصيل، والموقع عند تفعيله لعرض المتاجر القريبة.',
        ),
        SizedBox(height: 24.h),
        const _SectionTitle(title: 'مزودو الخدمات والأطراف الثالثة'),
        const _ParagraphText(
          text:
              'لتشغيل التطبيق نعتمد على مزودي خدمات موثوقين قد تُعالَج لديهم بياناتك ضمن '
              'سياساتهم: Google Firebase (مثل المصادقة، قاعدة البيانات، التخزين، الإشعارات، '
              'تقارير الأعطال، والتحليلات)، وتسجيل الدخول عبر Google وApple عند اختيارك لذلك، '
              'إضافة إلى خوادمنا الخلفية لمعالجة الطلبات والحساب. لا نبيع بياناتك الشخصية.',
        ),
        SizedBox(height: 24.h),
        const _SectionTitle(title: 'استخدام البيانات'),
        const _ParagraphText(
          text:
              'نستخدم بياناتك لتشغيل الحساب، معالجة الطلبات، الإشعارات المتعلقة بالطلبات، '
              'وتحسين الاستقرار والأمان. يمكنك إيقاف إشعارات التسويق أو تعديل أذونات الموقع '
              'من إعدادات الجهاز أو التطبيق حيث ينطبق ذلك.',
        ),
        SizedBox(height: 24.h),
        const _SectionTitle(title: 'حماية البيانات'),
        const _ParagraphText(
          text:
              'نستخدم قنوات اتصال مشفّرة (مثل HTTPS) حيث ينطبق ذلك، ونطبّق ممارسات أمنية '
              'مناسبة لطبيعة الخدمة.',
        ),
        SizedBox(height: 24.h),
        const _SectionTitle(title: 'حقوقك'),
        const _ParagraphText(
          text:
              'يحق لك طلب تعديل بياناتك أو حذف حسابك من إعدادات الملف الشخصي حيث يتوفر ذلك، '
              'أو عبر التواصل مع الدعم عبر البريد أعلاه.',
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// TERMS & CONDITIONS SCREEN
// ══════════════════════════════════════════════════════════════════

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _LegalPageScaffold(
      title: 'الشروط والأحكام',
      icon: Icons.gavel_outlined,
      children: [
        const _SectionTitle(title: 'شروط الاستخدام'),
        const _ParagraphText(
          text:
              'باستخدامك لتطبيق لينك، فإنك توافق على الالتزام بالشروط والأحكام التالية. '
              'يُرجى قراءتها بعناية قبل استخدام التطبيق.',
        ),
        SizedBox(height: 24.h),
        const _SectionTitle(title: 'الطلبات والتوصيل'),
        const _BulletList(items: [
          'جميع الطلبات نهائية بعد التأكيد من المتجر.',
          'يمكن إلغاء الطلب قبل تأكيده من المتجر.',
          'رسوم التوصيل تُحدد حسب المحافظة وتُعرض قبل إتمام الطلب.',
          'أوقات التوصيل تقديرية وقد تختلف حسب الظروف.',
        ]),
        SizedBox(height: 24.h),
        const _SectionTitle(title: 'سياسة الإرجاع'),
        const _BulletList(items: [
          'يمكن طلب الإرجاع خلال 7 أيام من الاستلام.',
          'يجب أن يكون المنتج بحالته الأصلية وبتغليفه الكامل.',
          'بعض المنتجات غير قابلة للإرجاع (منتجات شخصية، أغذية).',
          'تتحمل تكاليف إعادة الشحن في حال عدم وجود عيب في المنتج.',
        ]),
        SizedBox(height: 24.h),
        const _SectionTitle(title: 'المسؤولية'),
        const _ParagraphText(
          text:
              'لينك منصة وسيطة بين العميل والمتجر. المتجر مسؤول عن جودة المنتجات وصحة الأوصاف. '
              'نسعى لحل أي خلاف بين الطرفين بشكل عادل.',
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// SHARED WIDGETS
// ══════════════════════════════════════════════════════════════════

class _LegalPageScaffold extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _LegalPageScaffold({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_forward, color: AppColors.neutral900),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        title: Text(
          title,
          style: GoogleFonts.cairo(
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.neutral900,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.all(20.w),
        children: [
          // Header icon
          Container(
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.primary500.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 32, color: AppColors.primary500),
                ),
                SizedBox(height: 12.h),
                Text(
                  title,
                  style: GoogleFonts.cairo(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w800,
                    color: AppColors.neutral900,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          // Content
          Container(
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Text(
        title,
        style: GoogleFonts.cairo(
          fontSize: 17.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.neutral900,
        ),
      ),
    );
  }
}

class _ParagraphText extends StatelessWidget {
  final String text;
  const _ParagraphText({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.cairo(
        fontSize: 14.sp,
        color: AppColors.neutral700,
        height: 1.8,
      ),
    );
  }
}

class _BulletList extends StatelessWidget {
  final List<String> items;
  const _BulletList({required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items.map((item) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 4.h),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 8.h),
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.primary500,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  item,
                  style: GoogleFonts.cairo(
                    fontSize: 14.sp,
                    color: AppColors.neutral700,
                    height: 1.7,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
