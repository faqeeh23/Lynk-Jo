import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import 'presentation/providers/merchant_repository_provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';

/// Resolves image URL from API/Firestore field name variants (camelCase vs snake_case).
String? _storeMediaUrl(Map<String, dynamic> store, List<String> keys) {
  for (final k in keys) {
    final v = store[k];
    if (v == null) continue;
    final s = v.toString().trim();
    if (s.isNotEmpty) return s;
  }
  return null;
}

class MerchantSettingsScreen extends HookConsumerWidget {
  const MerchantSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    final isLoading = useState(true);
    final isSaving = useState(false);
    final storeId = useState<String?>(null);
    final storeData = useState<Map<String, dynamic>?>(null);

    // Form Inputs
    final nameAr = useTextEditingController();
    final nameEn = useTextEditingController();
    final description = useTextEditingController();
    final category = useTextEditingController();
    final phone = useTextEditingController();
    final whatsapp = useTextEditingController();
    final instagram = useTextEditingController();
    final facebook = useTextEditingController();
    final governorate = useTextEditingController();
    final area = useTextEditingController();
    final mapsLink = useTextEditingController();

    final logo = useState<({String? url, Uint8List? bytes, String? name})>(
        (url: null, bytes: null, name: null));
    final banner = useState<({String? url, Uint8List? bytes, String? name})>(
        (url: null, bytes: null, name: null));

    // Working Hours
    final workingHours = useState<Map<String, dynamic>>({
      'sun': {'start': '09:00', 'end': '22:00', 'isOpen': true},
      'mon': {'start': '09:00', 'end': '22:00', 'isOpen': true},
      'tue': {'start': '09:00', 'end': '22:00', 'isOpen': true},
      'wed': {'start': '09:00', 'end': '22:00', 'isOpen': true},
      'thu': {'start': '09:00', 'end': '22:00', 'isOpen': true},
      'fri': {'start': '09:00', 'end': '22:00', 'isOpen': true},
      'sat': {'start': '09:00', 'end': '22:00', 'isOpen': true},
    });

    final dayLabels = {
      'sun': 'الأحد',
      'mon': 'الإثنين',
      'tue': 'الثلاثاء',
      'wed': 'الأربعاء',
      'thu': 'الخميس',
      'fri': 'الجمعة',
      'sat': 'السبت',
    };

    Future<void> loadStoreData() async {
      if (user == null) return;
      final uid = user['uid'] ?? user['id'] ?? '';
      final result =
          await ref.read(merchantRepositoryProvider).getMyStore(uid);
      result.fold(
        (f) {
          debugPrint('Error loading store data: ${f.message}');
          isLoading.value = false;
        },
        (myStore) {
          storeId.value = myStore['id']?.toString();
          storeData.value = myStore;

          nameAr.text = myStore['name_ar'] ?? '';
          nameEn.text = myStore['name'] ?? '';
          description.text = myStore['description'] ?? '';
          category.text = myStore['category'] ?? '';
          phone.text = myStore['phone'] ?? '';
          whatsapp.text = myStore['whatsapp_phone'] ?? '';
          instagram.text = myStore['instagram_link'] ?? '';
          facebook.text = myStore['facebook_link'] ?? '';
          governorate.text = myStore['governorate'] ?? '';
          area.text = myStore['area'] ?? '';
          mapsLink.text = myStore['location_url'] ?? '';

          if (myStore['working_hours'] != null) {
            try {
              if (myStore['working_hours'] is String) {
                workingHours.value = Map<String, dynamic>.from(
                    jsonDecode(myStore['working_hours']));
              } else {
                workingHours.value =
                    Map<String, dynamic>.from(myStore['working_hours']);
              }
            } catch (e) {
              debugPrint('Error parsing working hours: $e');
            }
          }

          logo.value = (
            url: _storeMediaUrl(myStore, const [
              'logoUrl',
              'logo_url',
              'logo',
            ]),
            bytes: null,
            name: null,
          );
          banner.value = (
            url: _storeMediaUrl(myStore, const [
              'bannerUrl',
              'banner_url',
              'banner',
            ]),
            bytes: null,
            name: null,
          );
          isLoading.value = false;
        },
      );
    }

    final ownerUid = user?['uid']?.toString() ?? user?['id']?.toString();

    useEffect(() {
      if (ownerUid == null || ownerUid.isEmpty) {
        isLoading.value = false;
        return null;
      }
      loadStoreData();
      return null;
    }, [ownerUid]);

    // ...

    Future<void> pickImage(bool isLogo) async {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: isLogo ? 512 : 1024,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        if (isLogo) {
          logo.value = (url: null, bytes: bytes, name: image.name);
        } else {
          banner.value = (url: null, bytes: bytes, name: image.name);
        }
      }
    }

    Future<void> save() async {
      if (storeId.value == null) return;
      isSaving.value = true;
      final fields = {
        'name': nameEn.text,
        'name_ar': nameAr.text,
        'description': description.text,
        'category': category.text,
        'phone': phone.text,
        'whatsapp_phone': whatsapp.text,
        'instagram_link': instagram.text,
        'facebook_link': facebook.text,
        'governorate': governorate.text,
        'area': area.text,
        'location_url': mapsLink.text,
        'working_hours': jsonEncode(workingHours.value),
      };
      final result = await ref.read(merchantRepositoryProvider).updateStore(
        storeId.value!,
        fields,
        logoBytes: logo.value.bytes,
        logoName: logo.value.name,
        bannerBytes: banner.value.bytes,
        bannerName: banner.value.name,
      );
      if (context.mounted) {
        result.fold(
          (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: const Text("فشل تحديث البيانات"),
              backgroundColor: Theme.of(context).colorScheme.error)),
          (_) {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("تم تحديث البيانات بنجاح")));
            context.pop();
          },
        );
      }
      isSaving.value = false;
    }


    void openTimePicker(String day, String field) {
      final List<String> timeOptions = List.generate(48, (i) {
        final hours = (i ~/ 2).toString().padLeft(2, '0');
        final minutes = (i % 2 == 0) ? '00' : '30';
        return "$hours:$minutes";
      });

      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => Container(
          padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 15.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("اختر الوقت",
                  style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold, fontSize: 18.sp)),
              SizedBox(height: 15.h),
              SizedBox(
                height: 300,
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 100,
                      childAspectRatio: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10),
                  itemCount: timeOptions.length,
                  itemBuilder: (ctx, idx) {
                    final time = timeOptions[idx];
                    final isSelected = workingHours.value[day][field] == time;
                    return GestureDetector(
                      onTap: () {
                        workingHours.value = {
                          ...workingHours.value,
                          day: {...workingHours.value[day], field: time}
                        };
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary500
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(
                              color: isSelected
                                  ? AppColors.primary500
                                  : const Color(0xFFE2E8F0)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          time,
                          style: AppTextStyles.labelSmall(
                            color: isSelected
                                ? AppColors.textOnPrimary
                                : AppColors.textSecondary,
                          ).copyWith(fontSize: 13.sp),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (isLoading.value) {
      return const Scaffold(
          body: Center(
              child: CircularProgressIndicator(color: AppColors.primary500)));
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "إعدادات المتجر",
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_forward),
        ),
        actions: [
          TextButton(
            onPressed: isSaving.value ? null : save,
            child: isSaving.value
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: AppColors.primary500, strokeWidth: 2))
                : Text("حفظ",
                    style: GoogleFonts.cairo(
                        color: AppColors.primary500,
                        fontWeight: FontWeight.bold,
                        fontSize: 16.sp)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Banner & Logo
            SizedBox(
              height: 200,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  GestureDetector(
                    onTap: () => pickImage(false),
                    child: Container(
                      width: double.infinity,
                      height: 150,
                      decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
                      child: banner.value.bytes != null
                          ? Image.memory(banner.value.bytes!, fit: BoxFit.cover)
                          : (banner.value.url != null &&
                                  banner.value.url!.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: banner.value.url!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: 150,
                                  placeholder: (_, __) => const Center(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primary500,
                                    ),
                                  ),
                                  errorWidget: (_, __, ___) => const Center(
                                    child: Icon(Icons.image_not_supported,
                                        size: 40, color: Color(0xFFCBD5E1)),
                                  ),
                                )
                              : const Center(
                                  child: Icon(Icons.image,
                                      size: 40, color: Color(0xFFCBD5E1)))),
                    ),
                  ),
                  Positioned(
                    bottom: 0.h,
                    right: 20.w,
                    child: GestureDetector(
                      onTap: () => pickImage(true),
                      child: Container(
                        padding: EdgeInsets.all(4.w),
                        decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.shadowColor
                                    .withValues(alpha: 0.12),
                                blurRadius: 10,
                              )
                            ]),
                        child: logo.value.bytes != null
                            ? CircleAvatar(
                                radius: 45,
                                backgroundColor: const Color(0xFFF1F5F9),
                                backgroundImage:
                                    MemoryImage(logo.value.bytes!),
                              )
                            : (logo.value.url != null &&
                                    logo.value.url!.isNotEmpty
                                ? CircleAvatar(
                                    radius: 45,
                                    backgroundColor: const Color(0xFFF1F5F9),
                                    child: ClipOval(
                                      child: CachedNetworkImage(
                                        imageUrl: logo.value.url!,
                                        width: 90,
                                        height: 90,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, __, ___) =>
                                            const Icon(
                                          Icons.store,
                                          size: 40,
                                          color: Color(0xFFCBD5E1),
                                        ),
                                        placeholder: (_, __) =>
                                            const Center(
                                          child: SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.primary500,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                : const CircleAvatar(
                                    radius: 45,
                                    backgroundColor: Color(0xFFF1F5F9),
                                    child: Icon(
                                      Icons.store,
                                      size: 40,
                                      color: Color(0xFFCBD5E1),
                                    ),
                                  )),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10.h,
                    left: 10.w,
                    child: Container(
                      padding: EdgeInsets.all(8.w),
                      decoration: BoxDecoration(
                          color: AppColors.overlayDark,
                          shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt,
                          color: AppColors.textOnPrimary, size: 16),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: EdgeInsets.all(20.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _SettingsField(
                      label: "اسم المتجر (عربي)",
                      controller: nameAr,
                      hint: "اسم المتجر بالعربي"),
                  SizedBox(height: 20.h),
                  _SettingsField(
                      label: "Store Name (English)",
                      controller: nameEn,
                      hint: "Store name in English",
                      textAlign: TextAlign.left),
                  SizedBox(height: 20.h),
                  _SettingsField(
                      label: "تصنيف المتجر",
                      controller: category,
                      hint: "مثال: الملابس، الأحذية..."),
                  SizedBox(height: 20.h),
                  _SettingsField(
                      label: "نبذة عن المتجر",
                      controller: description,
                      hint: "وصف مختصر للمتجر...",
                      maxLines: 4),
                  Padding(
                      padding: EdgeInsets.symmetric(vertical: 20.h),
                      child: const Divider(color: Color(0xFFF1F5F9))),
                  Text(
                    "معلومات التواصل",
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary600,
                        ),
                  ),
                  SizedBox(height: 15.h),
                  _SettingsField(
                      label: "رقم الهاتف",
                      controller: phone,
                      hint: "+962...",
                      keyboardType: TextInputType.phone),
                  SizedBox(height: 20.h),
                  _IconField(
                      label: "واتساب (اختياري)",
                      controller: whatsapp,
                      hint: "+962...",
                      icon: HeroIcons.chatBubbleOvalLeft),
                  SizedBox(height: 20.h),
                  _IconField(
                      label: "انستقرام (اختياري)",
                      controller: instagram,
                      hint: "@username",
                      icon: HeroIcons.camera),
                  SizedBox(height: 20.h),
                  _IconField(
                      label: "فيسبوك (اختياري)",
                      controller: facebook,
                      hint: "https://facebook.com/...",
                      icon: HeroIcons.globeAlt),
                  Padding(
                      padding: EdgeInsets.symmetric(vertical: 20.h),
                      child: const Divider(color: Color(0xFFF1F5F9))),
                  Text("موقع المتجر",
                      style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 16.sp,
                          color: AppColors.primary600)),
                  SizedBox(height: 15.h),
                  Row(
                    children: [
                      Expanded(
                          child: _SettingsField(
                              label: "المنطقة",
                              controller: area,
                              hint: "حي العليا")),
                      SizedBox(width: 15.w),
                      Expanded(
                          child: _SettingsField(
                              label: "المحافظة",
                              controller: governorate,
                              hint: "مثال: الرياض")),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  _SettingsField(
                      label: "رابط الموقع (Google Maps)",
                      controller: mapsLink,
                      hint: "https://maps.google.com/..."),
                  Padding(
                      padding: EdgeInsets.symmetric(vertical: 20.h),
                      child: const Divider(color: Color(0xFFF1F5F9))),
                  Text("ساعات العمل",
                      style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 16.sp,
                          color: AppColors.primary600)),
                  SizedBox(height: 15.h),
                  ...(['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'])
                      .map((day) {
                    final dayData = workingHours.value[day];
                    final isOpen = dayData['isOpen'] == true;
                    return Container(
                      margin: EdgeInsets.only(bottom: 12.h),
                      padding: EdgeInsets.all(15.w),
                      decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12.r)),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              ChoiceChip(
                                label: Text(isOpen ? "مفتوح" : "مغلق"),
                                selected: isOpen,
                                onSelected: (val) {
                                  workingHours.value = {
                                    ...workingHours.value,
                                    day: {...dayData, 'isOpen': val}
                                  };
                                },
                                selectedColor: const Color(0xFFDCFCE7),
                                backgroundColor: const Color(0xFFE2E8F0),
                                labelStyle: GoogleFonts.cairo(
                                    color: isOpen
                                        ? const Color(0xFF166534)
                                        : const Color(0xFF64748B),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.sp),
                                side: BorderSide.none,
                              ),
                              Text(dayLabels[day]!,
                                  style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15.sp)),
                            ],
                          ),
                          if (isOpen) ...[
                            SizedBox(height: 12.h),
                            Row(
                              children: [
                                Expanded(
                                    child: _TimeBox(
                                        label: "إلى",
                                        time: dayData['end'],
                                        onTap: () =>
                                            openTimePicker(day, 'end'))),
                                SizedBox(width: 15.w),
                                Expanded(
                                    child: _TimeBox(
                                        label: "من",
                                        time: dayData['start'],
                                        onTap: () =>
                                            openTimePicker(day, 'start'))),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                  SizedBox(height: 50.h),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final TextAlign textAlign;
  final TextInputType keyboardType;
  final int maxLines;

  const _SettingsField({
    required this.label,
    required this.controller,
    required this.hint,
    this.textAlign = TextAlign.right,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label,
            style:
                GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14.sp)),
        SizedBox(height: 8.h),
        TextField(
          controller: controller,
          textAlign: textAlign,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle:
                GoogleFonts.cairo(color: const Color(0xFFCBD5E1), fontSize: 14.sp),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            contentPadding:
                EdgeInsets.symmetric(horizontal: 15.w, vertical: 12.h),
          ),
        ),
      ],
    );
  }
}

class _IconField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final HeroIcons icon;

  const _IconField(
      {required this.label,
      required this.controller,
      required this.hint,
      required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label,
            style:
                GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14.sp)),
        SizedBox(height: 8.h),
        TextField(
          controller: controller,
          textAlign: TextAlign.right,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle:
                GoogleFonts.cairo(color: const Color(0xFFCBD5E1), fontSize: 14.sp),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            prefixIcon: Padding(
                padding: EdgeInsets.all(12.w),
                child:
                    HeroIcon(icon, size: 20, color: const Color(0xFF64748B))),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            contentPadding:
                EdgeInsets.symmetric(horizontal: 15.w, vertical: 12.h),
          ),
        ),
      ],
    );
  }
}

class _TimeBox extends StatelessWidget {
  final String label;
  final String time;
  final VoidCallback onTap;
  const _TimeBox(
      {required this.label, required this.time, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: AppTextStyles.captionSmall(color: AppColors.textSecondary)
              .copyWith(fontSize: 12.sp),
        ),
        SizedBox(height: 5.h),
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 12.h),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(color: AppColors.borderColor),
            ),
            alignment: Alignment.center,
            child: Text(
              time,
              style: AppTextStyles.labelMedium(color: AppColors.textPrimary),
            ),
          ),
        ),
      ],
    );
  }
}
