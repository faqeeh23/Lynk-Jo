import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../presentation/providers/merchant_repository_provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class DeliveryFeesScreen extends HookConsumerWidget {
  const DeliveryFeesScreen({super.key});

  // All Jordanian governorates
  static const List<String> governorates = [
    "عمان",
    "إربد",
    "الزرقاء",
    "المفرق",
    "جرش",
    "عجلون",
    "الكرك",
    "الطفيلة",
    "معان",
    "العقبة",
    "مادبا",
    "البلقاء",
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    final isLoading = useState(true);
    final isSaving = useState(false);
    final storeId = useState<String?>(null);
    final defaultFee = useState<double>(3.0);
    final fees = useState<Map<String, double>>({});
    final controllers = useState<Map<String, TextEditingController>>({});
    final defaultController = useTextEditingController(text: '3.0');

    // Derive storeId + load existing fees
    Future<void> loadData() async {
      if (user == null) return;
      try {
        final uid = user['uid'] ?? user['id'] ?? '';
        final storeResult =
            await ref.read(merchantRepositoryProvider).getMyStore(uid);

        await storeResult.fold(
          (_) async {},
          (myStore) async {
            final sid = myStore['id']?.toString();
            if (sid == null) return;
            storeId.value = sid;

            final feesResult =
                await ref.read(merchantRepositoryProvider).getDeliveryFees(sid);
            feesResult.fold(
              (_) {},
              (data) {
                if (data['success'] == true && data['delivery_fees'] != null) {
                  final feesData = data['delivery_fees'];
                  defaultFee.value =
                      (feesData['default_fee'] ?? 3.0).toDouble();
                  defaultController.text =
                      defaultFee.value.toStringAsFixed(1);

                  final Map<String, double> loadedFees = {};
                  if (feesData['fees'] != null) {
                    (feesData['fees'] as Map).forEach((key, value) {
                      loadedFees[key.toString()] = (value as num).toDouble();
                    });
                  }
                  fees.value = loadedFees;

                  for (final gov in governorates) {
                    controllers.value[gov]?.text =
                        loadedFees[gov]?.toStringAsFixed(1) ?? '';
                  }
                }
              },
            );
          },
        );
      } catch (e) {
        debugPrint('Error loading delivery fees: $e');
      } finally {
        isLoading.value = false;
      }
    }

    Future<void> save() async {
      if (storeId.value == null) return;
      isSaving.value = true;
      final Map<String, double> newFees = {};
      for (final gov in governorates) {
        final ctrl = controllers.value[gov];
        if (ctrl != null && ctrl.text.isNotEmpty) {
          final val = double.tryParse(ctrl.text);
          if (val != null) newFees[gov] = val;
        }
      }
      final newDefault = double.tryParse(defaultController.text) ?? 3.0;

      final result = await ref.read(merchantRepositoryProvider).updateDeliveryFees(
        storeId.value!,
        {'fees': newFees, 'default_fee': newDefault},
      );

      if (context.mounted) {
        result.fold(
          (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("حدث خطأ أثناء الحفظ", style: GoogleFonts.cairo()),
            backgroundColor: Colors.red,
          )),
          (_) {
            fees.value = newFees;
            defaultFee.value = newDefault;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text("تم حفظ أسعار التوصيل بنجاح",
                  style: GoogleFonts.cairo()),
              backgroundColor: Colors.green,
            ));
          },
        );
      }
      isSaving.value = false;
    }

    // Initialize controllers first (must run before loadData)
    useEffect(() {
      if (controllers.value.isEmpty) {
        final Map<String, TextEditingController> ctrls = {};
        for (final gov in governorates) {
          ctrls[gov] = TextEditingController();
        }
        controllers.value = ctrls;
      }
      return null;
    }, []);

    useEffect(() {
      loadData();
      return () {
        for (final c in controllers.value.values) {
          c.dispose();
        }
      };
    }, [user != null]);

    if (isLoading.value) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary500),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "أسعار التوصيل",
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
            fontSize: 17.sp,
            color: const Color(0xFF1E293B),
          ),
        ),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_forward, color: Color(0xFF1E293B)),
        ),
        actions: [
          if (isSaving.value)
            Padding(
              padding: EdgeInsets.all(16.w),
              child: const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary500,
                ),
              ),
            )
          else
            IconButton(
              onPressed: save,
              icon: const HeroIcon(HeroIcons.check,
                  color: AppColors.primary500, size: 24),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Info banner
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary500.withValues(alpha: 0.1),
                    AppColors.primary600.withValues(alpha: 0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: AppColors.primary500.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                textDirection: TextDirection.rtl,
                children: [
                  const HeroIcon(HeroIcons.informationCircle,
                      size: 24, color: AppColors.primary500),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      "حدد سعر التوصيل لكل محافظة. الحقول الفارغة ستستخدم السعر الافتراضي.",
                      style: GoogleFonts.cairo(
                        fontSize: 13.sp,
                        color: AppColors.primary600,
                        height: 1.5,
                      ),
                      textDirection: TextDirection.rtl,
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 24.h),

            // Default fee
            Text("السعر الافتراضي",
                style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 16.sp,
                    color: const Color(0xFF1E293B))),
            SizedBox(height: 8.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                    color: AppColors.primary500.withValues(alpha: 0.3)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary500.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Text("د.أ",
                      style: GoogleFonts.cairo(
                          color: AppColors.primary500,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.sp)),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: TextField(
                      controller: defaultController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 18.sp,
                          color: AppColors.primary600),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: "3.0",
                        hintStyle: GoogleFonts.cairo(color: Colors.grey[400]),
                      ),
                    ),
                  ),
                  const HeroIcon(HeroIcons.truck,
                      size: 22, color: AppColors.primary500),
                ],
              ),
            ),

            SizedBox(height: 30.h),

            // Per-governorate fees
            Text("أسعار حسب المحافظة",
                style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 16.sp,
                    color: const Color(0xFF1E293B))),
            SizedBox(height: 4.h),
            Text("اترك الحقل فارغاً لاستخدام السعر الافتراضي",
                style: GoogleFonts.cairo(
                    fontSize: 12.sp, color: const Color(0xFF94A3B8))),
            SizedBox(height: 16.h),

            // Governorate cards
            ...governorates.map((gov) => _GovernorateRow(
                  governorate: gov,
                  controller: controllers.value[gov] ?? TextEditingController(),
                  defaultFee: defaultFee.value,
                )),

            SizedBox(height: 30.h),

            // Save button
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: isSaving.value ? null : save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary500,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  elevation: 0,
                ),
                child: isSaving.value
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text("حفظ أسعار التوصيل",
                        style: GoogleFonts.cairo(
                            fontSize: 16.sp, fontWeight: FontWeight.bold)),
              ),
            ),
            SizedBox(height: 30.h),
          ],
        ),
      ),
    );
  }
}

class _GovernorateRow extends StatelessWidget {
  final String governorate;
  final TextEditingController controller;
  final double defaultFee;

  const _GovernorateRow({
    required this.governorate,
    required this.controller,
    required this.defaultFee,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Price input
          SizedBox(
            width: 90,
            child: TextField(
              controller: controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 16.sp,
                color: const Color(0xFF1E293B),
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: defaultFee.toStringAsFixed(1),
                hintStyle:
                    GoogleFonts.cairo(color: Colors.grey[300], fontSize: 14.sp),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          Text(" د.أ",
              style: GoogleFonts.cairo(
                  fontSize: 13.sp,
                  color: const Color(0xFF94A3B8),
                  fontWeight: FontWeight.w600)),
          const Spacer(),
          // Governorate name
          Text(
            governorate,
            style: GoogleFonts.cairo(
              fontSize: 15.sp,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF334155),
            ),
          ),
          SizedBox(width: 10.w),
          Container(
            padding: EdgeInsets.all(6.w),
            decoration: BoxDecoration(
              color: AppColors.primary500.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: const HeroIcon(HeroIcons.mapPin,
                size: 16, color: AppColors.primary500),
          ),
        ],
      ),
    );
  }
}
