import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/models/product_model.dart' show TargetAudience;
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/ux_enhancements.dart';
import '../presentation/providers/merchant_repository_provider.dart';

class AddProductScreen extends HookConsumerWidget {
  const AddProductScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    final step = useState(1);
    final isSubmitting = useState(false);
    final showAdvanced = useState(false);
    final storeId = useState<String?>(null);

    // Form State
    final nameAr = useTextEditingController();
    final price = useTextEditingController();
    final description = useTextEditingController();
    final descriptionShort = useTextEditingController();
    final availabilityNote = useTextEditingController();
    final perfumeVolume = useTextEditingController();
    final tags = useTextEditingController();

    final priceType = useState('ask');
    final mainCategory = useState('ملابس');
    final subCategory = useState('تيشيرت');
    final selectedColors = useState<List<String>>([]);
    final selectedSizes = useState<List<String>>([]);
    final audience = useState<TargetAudience?>(null);
    final season = useState('');
// Imports will be consolidated in next step to remove dart:io cleanly
// For now replacing logic.

    final images =
        useState<List<({String name, Uint8List bytes})>>([]); // Changed type

    // ...

    final mainCategories = ['ملابس', 'عطور', 'احذية', 'اكسسوارات', 'هدايا'];
    final subCategories = {
      'ملابس': [
        'تيشيرت',
        'بنطلون',
        'هودي',
        'جاكيت',
        'قميص',
        'شورت',
        'فستان',
        'معطف',
        'سويتر'
      ],
      'عطور': ['رجالي', 'نسائي', 'عطر مختلط', 'عطر خفيف'],
      'احذية': [
        'حذاء رياضي',
        'حذاء كلاسيكي',
        'شبشب',
        'حذاء عالي',
        'حذاء بدون كعب'
      ],
      'اكسسوارات': ['حقيبة', 'ساعة', 'نظارة', 'حزام', 'خاتم'],
      'هدايا': ['هدايا نسائية', 'هدايا رجالية', 'هدايا أطفال', 'مجموعات هدايا'],
    };

    final priceTypes = [
      {
        'value': 'ask',
        'label': 'اسأل المتجر',
        'icon': HeroIcons.chatBubbleLeftEllipsis
      },
      {'value': 'fixed', 'label': 'سعر ثابت', 'icon': HeroIcons.tag},
      {
        'value': 'approximate',
        'label': 'سعر تقريبي',
        'icon': HeroIcons.arrowsRightLeft
      },
    ];

    final availableSizes = useMemoized(() {
      if (['تيشيرت', 'بنطلون', 'هودي', 'جاكيت', 'قميص', 'شورت', 'سويتر']
          .contains(subCategory.value)) {
        return ['XS', 'S', 'M', 'L', 'XL', 'XXL'];
      } else if (['حذاء رياضي', 'حذاء كلاسيكي', 'شبشب', 'حذاء عالي']
          .contains(subCategory.value)) {
        return ['36', '37', '38', '39', '40', '41', '42', '43', '44', '45'];
      } else if (subCategory.value == 'خاتم') {
        return ['5', '6', '7', '8', '9'];
      }
      return <String>[];
    }, [subCategory.value]);

    Future<void> pickImages() async {
      final ImagePicker picker = ImagePicker();
      final List<XFile> result = await picker.pickMultiImage(
        imageQuality: 70,
        maxWidth: 1024,
      );
      if (result.isNotEmpty) {
        final remaining = 5 - images.value.length;
        if (remaining > 0) {
          final newImages = <({String name, Uint8List bytes})>[];
          for (var file in result.take(remaining)) {
            final bytes = await IsolateImageProcessor.readBytes(file.path);
            newImages.add((name: file.name, bytes: bytes));
          }
          images.value = [...images.value, ...newImages];
        }
      }
    }

    void removeImage(int index) {
      images.value = List.from(images.value)..removeAt(index);
    }

    // ...

    Future<void> submit() async {
      if (storeId.value == null) return;
      isSubmitting.value = true;

      final fields = <String, dynamic>{
        'shop_id': storeId.value!,
        'name_ar': nameAr.text,
        'category': mainCategory.value,
        'category_ai': '${mainCategory.value}_${subCategory.value}',
        'clothing_type': subCategory.value,
        if (priceType.value != 'ask' && price.text.isNotEmpty) ...{
          'price': price.text,
          'price_type': priceType.value,
        } else ...{
          'price_type': 'ask',
        },
        if (description.text.isNotEmpty) 'description': description.text,
        if (descriptionShort.text.isNotEmpty)
          'description_short': descriptionShort.text,
        if (selectedColors.value.isNotEmpty)
          'colors': selectedColors.value.join(','),
        if (selectedSizes.value.isNotEmpty)
          'sizes': selectedSizes.value.join(','),
        if (audience.value != null) 'audience': audience.value!.dbValue,
        if (season.value.isNotEmpty) 'season': season.value,
        if (availabilityNote.text.isNotEmpty)
          'availability_note': availabilityNote.text,
        if (perfumeVolume.text.isNotEmpty)
          'perfume_volume': perfumeVolume.text,
        if (tags.text.isNotEmpty) 'tags': tags.text,
      };

      final result = await ref
          .read(merchantRepositoryProvider)
          .addProductWithImages(fields, images.value);

      if (context.mounted) {
        result.fold(
          (f) {
            debugPrint('Error submitting product: ${f.message}');
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text("فشل حفظ المنتج"), backgroundColor: Colors.red));
          },
          (_) {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("تمت إضافة المنتج بنجاح")));
            context.pop();
          },
        );
      }
      isSubmitting.value = false;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          step.value == 1 ? "إضافة منتج جديد" : "تفاصيل إضافية",
          style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 17.sp,
              color: const Color(0xFF1E293B)),
        ),
        leading: IconButton(
          onPressed: () => step.value == 1 ? context.pop() : step.value = 1,
          icon: Icon(step.value == 1 ? Icons.close : Icons.arrow_forward,
              color: const Color(0xFF1E293B)),
        ),
        actions: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
            margin: EdgeInsets.symmetric(vertical: 12.h, horizontal: 10.w),
            decoration: BoxDecoration(
                color: AppColors.primary50,
                borderRadius: BorderRadius.circular(12.r)),
            child: Center(
                child: Text("${step.value}/2",
                    style: GoogleFonts.cairo(
                        color: AppColors.primary500,
                        fontWeight: FontWeight.bold,
                        fontSize: 13.sp))),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (step.value == 1) ...[
              const _FormSectionTitle(
                  title: "صور المنتج", icon: HeroIcons.camera),
              Text("الصور أهم جزء في العرض! أضف صوراً واضحة وجذابة",
                  textAlign: TextAlign.right,
                  style: GoogleFonts.cairo(fontSize: 12.sp, color: Colors.grey)),
              SizedBox(height: 15.h),
              _ImagePickerGrid(
                images: images.value,
                onAdd: pickImages,
                onRemove: removeImage,
              ),
              SizedBox(height: 25.h),
              _FormField(
                  label: "اسم المنتج *",
                  controller: nameAr,
                  hint: "مثال: فستان سهرة أحمر"),
              SizedBox(height: 20.h),
              _CategoryPicker(
                label: "الفئة *",
                options: mainCategories,
                selected: mainCategory.value,
                onSelected: (val) {
                  mainCategory.value = val;
                  subCategory.value = subCategories[val]![0];
                  selectedSizes.value = [];
                },
              ),
              SizedBox(height: 20.h),
              _CategoryPicker(
                label: "النوع *",
                options: subCategories[mainCategory.value]!,
                selected: subCategory.value,
                onSelected: (val) {
                  subCategory.value = val;
                  selectedSizes.value = [];
                },
              ),
            ] else ...[
              const _InfoBox(
                  text: "جميع الحقول أدناه اختيارية — أضفها الآن أو لاحقاً"),
              SizedBox(height: 20.h),
              const _FormSectionTitle(
                  title: "السعر", icon: HeroIcons.currencyDollar),
              SizedBox(height: 10.h),
              _PriceTypePicker(
                selected: priceType.value,
                onSelected: (val) => priceType.value = val,
                options: priceTypes,
              ),
              if (priceType.value != 'ask') ...[
                SizedBox(height: 10.h),
                _FormField(
                    label: "",
                    controller: price,
                    hint: "أدخل السعر بالدينار",
                    keyboardType: TextInputType.number),
              ],
              SizedBox(height: 20.h),
              const _FormSectionTitle(
                  title: "الألوان المتوفرة", icon: HeroIcons.swatch),
              _ColorPickerGrid(
                selected: selectedColors.value,
                onToggle: (val) {
                  if (selectedColors.value.contains(val)) {
                    selectedColors.value = List.from(selectedColors.value)
                      ..remove(val);
                  } else {
                    selectedColors.value = [...selectedColors.value, val];
                  }
                },
              ),
              if (availableSizes.isNotEmpty) ...[
                SizedBox(height: 20.h),
                const _FormSectionTitle(
                    title: "المقاسات المتوفرة", icon: HeroIcons.square2Stack),
                _SizePickerGrid(
                  options: availableSizes,
                  selected: selectedSizes.value,
                  onToggle: (val) {
                    if (selectedSizes.value.contains(val)) {
                      selectedSizes.value = List.from(selectedSizes.value)
                        ..remove(val);
                    } else {
                      selectedSizes.value = [...selectedSizes.value, val];
                    }
                  },
                ),
              ],
              SizedBox(height: 25.h),
              _FormField(
                label: "وصف قصير",
                controller: descriptionShort,
                hint: "وصف مختصر في سطر واحد...",
                maxLength: 100,
              ),
              SizedBox(height: 10.h),
              _AdvancedToggle(
                isOpen: showAdvanced.value,
                onToggle: () => showAdvanced.value = !showAdvanced.value,
              ),
              if (showAdvanced.value) ...[
                SizedBox(height: 15.h),
                _CategoryPicker(
                  label: "الفئة المستهدفة",
                  options: TargetAudience.values.map((e) => e.arabicName).toList(),
                  selected: audience.value?.arabicName ?? '',
                  onSelected: (val) => audience.value = TargetAudience.values
                      .firstWhere((e) => e.arabicName == val),
                ),
                SizedBox(height: 15.h),
                _CategoryPicker(
                  label: "الموسم",
                  options: const [
                    'ربيع 🌸',
                    'صيف ☀️',
                    'خريف 🍂',
                    'شتاء ❄️',
                    'جميع المواسم'
                  ],
                  selected: season.value,
                  onSelected: (val) => season.value = val,
                ),
                SizedBox(height: 20.h),
                _FormField(
                  label: "وصف تفصيلي",
                  controller: description,
                  hint: "تفاصيل كاملة عن المنتج...",
                  maxLines: 4,
                ),
                SizedBox(height: 15.h),
                _FormField(
                  label: "ملاحظة التوفر",
                  controller: availabilityNote,
                  hint: "مثال: متوفر بعدة ألوان ومقاسات...",
                ),
                SizedBox(height: 15.h),
                _FormField(
                  label: "الوسوم 🔍",
                  controller: tags,
                  hint: "رياضي، رجالي، أديداس... (افصل بفاصلة)",
                ),
              ],
            ],
            SizedBox(height: 100.h),
          ],
        ),
      ),
      bottomSheet: Container(
        padding: EdgeInsets.all(20.w),
        decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFF1F5F9)))),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: isSubmitting.value
                ? null
                : () {
                    if (step.value == 1) {
                      if (nameAr.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text("يرجى إدخال اسم المنتج")));
                        return;
                      }
                      if (images.value.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text("يرجى إضافة صورة واحدة على الأقل")));
                        return;
                      }
                      step.value = 2;
                    } else {
                      submit();
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary500,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.r)),
              disabledBackgroundColor: const Color(0xFFE2E8F0),
            ),
            child: isSubmitting.value
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        step.value == 1 ? "التالي" : "نشر المنتج",
                        style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 16.sp),
                      ),
                      SizedBox(width: 8.w),
                      Icon(step.value == 1 ? Icons.arrow_forward : Icons.check,
                          color: Colors.white, size: 20),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _FormSectionTitle extends StatelessWidget {
  final String title;
  final HeroIcons icon;
  const _FormSectionTitle({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(title,
              style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 15.sp,
                  color: const Color(0xFF1E293B))),
          SizedBox(width: 8.w),
          HeroIcon(icon, size: 18, color: const Color(0xFF1E293B)),
        ],
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final TextInputType keyboardType;
  final int? maxLength;
  final int maxLines;

  const _FormField({
    required this.label,
    required this.controller,
    required this.hint,
    this.keyboardType = TextInputType.text,
    this.maxLength,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (label.isNotEmpty) ...[
          Text(label,
              style:
                  GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14.sp)),
          SizedBox(height: 8.h),
        ],
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          maxLength: maxLength,
          textAlign: TextAlign.right,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle:
                GoogleFonts.cairo(color: const Color(0xFFCBD5E1), fontSize: 14.sp),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide.none),
            contentPadding:
                EdgeInsets.symmetric(horizontal: 15.w, vertical: 12.h),
          ),
        ),
      ],
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  final String label;
  final List<String> options;
  final String selected;
  final Function(String) onSelected;

  const _CategoryPicker(
      {required this.label,
      required this.options,
      required this.selected,
      required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label,
            style:
                GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14.sp)),
        SizedBox(height: 10.h),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          child: Row(
            children: options
                .map((opt) => Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: ChoiceChip(
                        label: Text(opt),
                        selected: selected == opt,
                        onSelected: (val) => onSelected(opt),
                        selectedColor: AppColors.primary500,
                        backgroundColor: const Color(0xFFF1F5F9),
                        labelStyle: GoogleFonts.cairo(
                          color: selected == opt
                              ? Colors.white
                              : const Color(0xFF64748B),
                          fontWeight: selected == opt
                              ? FontWeight.bold
                              : FontWeight.w600,
                        ),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20.r)),
                        side: BorderSide.none,
                        padding: EdgeInsets.symmetric(
                            horizontal: 12.w, vertical: 8.h),
                      ),
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _ImagePickerGrid extends StatelessWidget {
  final List<({String name, Uint8List bytes})> images;
  final VoidCallback onAdd;
  final Function(int) onRemove;

  const _ImagePickerGrid(
      {required this.images, required this.onAdd, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      textDirection: TextDirection.rtl,
      children: [
        for (var i = 0; i < images.length; i++)
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12.r),
                child: Image.memory(images[i].bytes,
                    width: 90, height: 90, fit: BoxFit.cover),
              ),
              Positioned(
                top: 5.h,
                right: 5.w,
                child: GestureDetector(
                  onTap: () => onRemove(i),
                  child: Container(
                    padding: EdgeInsets.all(4.w),
                    decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        shape: BoxShape.circle),
                    child:
                        const Icon(Icons.close, size: 14, color: Colors.white),
                  ),
                ),
              ),
              if (i == 0)
                Positioned(
                  bottom: 0.h,
                  left: 0.w,
                  right: 0.w,
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 2.h),
                    color: AppColors.primary500,
                    child: Text("رئيسية",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontSize: 9.sp,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ),
        if (images.length < 5)
          GestureDetector(
            onTap: onAdd,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: AppColors.primary50,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                    color: AppColors.primary200,
                    style: BorderStyle.solid), // Dash not easy in vanilla
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add, size: 30, color: AppColors.primary500),
                  Text("إضافة صور",
                      style: GoogleFonts.cairo(
                          fontSize: 11.sp,
                          color: AppColors.primary500,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PriceTypePicker extends StatelessWidget {
  final String selected;
  final Function(String) onSelected;
  final List<Map<String, dynamic>> options;

  const _PriceTypePicker(
      {required this.selected,
      required this.onSelected,
      required this.options});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: options
          .map((opt) {
            final isActive = selected == opt['value'];
            return Expanded(
              child: GestureDetector(
                onTap: () => onSelected(opt['value']),
                child: Container(
                  margin: EdgeInsets.symmetric(horizontal: 4.w),
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.primary50
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                        color: isActive
                            ? AppColors.primary500
                            : const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      HeroIcon(opt['icon'],
                          size: 18,
                          color: isActive
                              ? AppColors.primary500
                              : const Color(0xFF64748B)),
                      SizedBox(height: 6.h),
                      Text(opt['label'],
                          style: GoogleFonts.cairo(
                              fontSize: 11.sp,
                              color: isActive
                                  ? AppColors.primary500
                                  : const Color(0xFF64748B),
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            );
          })
          .toList()
          .reversed
          .toList(),
    );
  }
}

class _ColorPickerGrid extends StatelessWidget {
  final List<String> selected;
  final Function(String) onToggle;

  const _ColorPickerGrid({required this.selected, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final colors = [
      {'value': 'Black', 'label': 'أسود', 'hex': 0xFF000000},
      {'value': 'White', 'label': 'أبيض', 'hex': 0xFFFFFFFF},
      {'value': 'Red', 'label': 'أحمر', 'hex': 0xFFEF4444},
      {'value': 'Blue', 'label': 'أزرق', 'hex': 0xFF3B82F6},
      {'value': 'Green', 'label': 'أخضر', 'hex': 0xFF10B981},
      {'value': 'Yellow', 'label': 'أصفر', 'hex': 0xFFF59E0B},
      {'value': 'Pink', 'label': 'زهري', 'hex': 0xFFEC4899},
      {'value': 'Purple', 'label': 'بنفسجي', 'hex': 0xFFA855F7},
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      textDirection: TextDirection.rtl,
      children: colors.map((col) {
        final isActive = selected.contains(col['value']);
        return FilterChip(
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: Color(col['hex'] as int),
                  shape: BoxShape.circle,
                  border: col['value'] == 'White'
                      ? Border.all(color: Colors.grey.shade300)
                      : null,
                ),
              ),
              SizedBox(width: 8.w),
              Text(col['label'] as String),
            ],
          ),
          selected: isActive,
          onSelected: (val) => onToggle(col['value'] as String),
          selectedColor: AppColors.primary50,
          checkmarkColor: AppColors.primary500,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.r),
              side: BorderSide(
                  color: isActive
                      ? AppColors.primary500
                      : const Color(0xFFE2E8F0))),
        );
      }).toList(),
    );
  }
}

class _SizePickerGrid extends StatelessWidget {
  final List<String> options;
  final List<String> selected;
  final Function(String) onToggle;

  const _SizePickerGrid(
      {required this.options, required this.selected, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      textDirection: TextDirection.rtl,
      children: options.map((size) {
        final isActive = selected.contains(size);
        return FilterChip(
          label: Text(size),
          selected: isActive,
          onSelected: (val) => onToggle(size),
          selectedColor: AppColors.primary500,
          backgroundColor: const Color(0xFFF1F5F9),
          labelStyle: GoogleFonts.cairo(
            color: isActive ? Colors.white : const Color(0xFF64748B),
            fontWeight: FontWeight.bold,
          ),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
          side: BorderSide.none,
        );
      }).toList(),
    );
  }
}

class _AdvancedToggle extends StatelessWidget {
  final bool isOpen;
  final VoidCallback onToggle;
  const _AdvancedToggle({required this.isOpen, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 15.h),
        decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0xFFF1F5F9)))),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(isOpen ? Icons.expand_less : Icons.expand_more,
                color: AppColors.primary500),
            Text("✨ تفاصيل إضافية",
                style: GoogleFonts.cairo(
                    color: AppColors.primary500, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String text;
  const _InfoBox({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
          color: AppColors.primary50, borderRadius: BorderRadius.circular(12.r)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
              child: Text(text,
                  textAlign: TextAlign.right,
                  style: GoogleFonts.cairo(
                      color: AppColors.primary700, fontSize: 13.sp))),
          SizedBox(width: 8.w),
          const HeroIcon(HeroIcons.informationCircle,
              size: 20, color: AppColors.primary500),
        ],
      ),
    );
  }
}
