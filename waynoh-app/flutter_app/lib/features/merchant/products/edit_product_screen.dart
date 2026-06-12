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

// ─── Image model: either a remote URL or freshly picked bytes ────────────────
class _ProductImage {
  final String? url; // existing remote URL
  final Uint8List? bytes; // newly picked from gallery
  final String? name;

  const _ProductImage.remote(this.url)
      : bytes = null,
        name = null;
  const _ProductImage.local(this.bytes, this.name) : url = null;

  bool get isRemote => url != null;
  bool get isLocal => bytes != null;
}

// ════════════════════════════════════════════════════════════════════════════
class EditProductScreen extends HookConsumerWidget {
  final String productId;
  const EditProductScreen({super.key, required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = useState(true);
    final isSubmitting = useState(false);
    final showAdvanced = useState(false);

    // Form State
    final nameAr = useTextEditingController();
    final price = useTextEditingController();
    final description = useTextEditingController();
    final descriptionShort = useTextEditingController();
    final availabilityNote = useTextEditingController();
    final perfumeVolume = useTextEditingController();
    final tags = useTextEditingController();
    final quantity = useTextEditingController();

    final isActive = useState(true);
    final priceType = useState('ask');
    final mainCategory = useState('ملابس');
    final subCategory = useState('T-Shirt');
    final selectedColors = useState<List<String>>([]);
    final selectedSizes = useState<List<String>>([]);
    final audience = useState<TargetAudience>(TargetAudience.unisex);
    final season = useState('');

    // ── Images: ordered list of remote + local images ──────────────────────
    final images = useState<List<_ProductImage>>([]);

    final mainCategories = ['ملابس', 'عطور', 'احذية', 'اكسسوارات', 'هدايا'];
    final subCategories = {
      'ملابس': [
        'T-Shirt',
        'Pants',
        'Hoodie',
        'Jacket',
        'Shirt',
        'Shorts',
        'Dress',
        'Coat',
        'Sweater'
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

    // ── Load existing product ───────────────────────────────────────────────
    Future<void> loadProduct() async {
      isLoading.value = true;
      final productResult =
          await ref.read(merchantRepositoryProvider).getProduct(productId);
      productResult.fold(
        (f) {
          debugPrint('Error loading product: ${f.message}');
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("فشل تحميل المنتج")));
            context.pop();
          }
          isLoading.value = false;
        },
        (data) {
          final product = data['product'] ?? data;
          {

        nameAr.text = product['name_ar'] ?? '';
        price.text =
            product['price'] != null ? product['price'].toString() : '';
        priceType.value = product['price'] != null
            ? (product['price_type'] ?? 'fixed')
            : 'ask';
        description.text = product['description'] ?? '';
        descriptionShort.text = product['description_short'] ?? '';
        mainCategory.value = product['category'] ?? 'ملابس';
        subCategory.value = product['clothing_type'] ?? 'T-Shirt';
        isActive.value = product['isActive'] != false;

        // Quantity
        final q = product['quantity'];
        quantity.text = q != null ? q.toString() : '';

        // Colors
        if (product['colors'] != null) {
          if (product['colors'] is List) {
            selectedColors.value = List<String>.from(product['colors']);
          } else if (product['colors'] is String) {
            selectedColors.value = (product['colors'] as String)
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList();
          }
        }

        // Sizes
        if (product['sizes'] != null) {
          if (product['sizes'] is List) {
            selectedSizes.value = List<String>.from(product['sizes']);
          } else if (product['sizes'] is String) {
            selectedSizes.value = (product['sizes'] as String)
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList();
          }
        }

        audience.value = TargetAudience.fromDb(product['audience']?.toString());
        season.value = product['season'] ?? '';
        availabilityNote.text = product['availability_note'] ?? '';
        perfumeVolume.text = product['perfume_volume'] ?? '';

        if (product['tags'] != null) {
          tags.text = (product['tags'] is List)
              ? (product['tags'] as List).join(', ')
              : product['tags'].toString();
        }

        // ── Images (ordered) ────────────────────────────────────────────────
        final rawImages = List<String>.from(product['images'] ?? []);
        if (rawImages.isEmpty && product['image_url'] != null) {
          rawImages.add(product['image_url']);
        }
          images.value =
              rawImages.map((u) => _ProductImage.remote(u)).toList();
          isLoading.value = false;
          }
        },
      );
    }

    useEffect(() {
      loadProduct();
      return null;
    }, [productId]);

    // ── Size helper ─────────────────────────────────────────────────────────
    final availableSizes = useMemoized(() {
      final type = subCategory.value.toLowerCase();
      if (['t-shirt', 'shirt', 'hoodie', 'jacket', 'coat', 'sweater']
          .contains(type)) {
        return ['XS', 'S', 'M', 'L', 'XL', 'XXL'];
      }
      if (type == 'dress') return ['XS', 'S', 'M', 'L', 'XL'];
      if (['pants', 'jeans', 'trousers', 'shorts'].contains(type)) {
        return ['28', '30', '32', '34', '36', '38', '40'];
      }
      if (type.contains('حذاء')) {
        return ['39', '40', '41', '42', '43', '44', '45'];
      }
      return <String>[];
    }, [subCategory.value]);

    // ── Image actions ───────────────────────────────────────────────────────
    Future<void> pickImages() async {
      final picker = ImagePicker();
      final result =
          await picker.pickMultiImage(imageQuality: 70, maxWidth: 1024);
      if (result.isNotEmpty) {
        final remaining = 5 - images.value.length;
        if (remaining <= 0) return;
        final newImgs = <_ProductImage>[];
        for (final file in result.take(remaining)) {
          final bytes = await IsolateImageProcessor.readBytes(file.path);
          newImgs.add(_ProductImage.local(bytes, file.name));
        }
        images.value = [...images.value, ...newImgs];
      }
    }

    void removeImage(int index) {
      final list = List<_ProductImage>.from(images.value);
      list.removeAt(index);
      images.value = list;
    }

    void reorderImages(int oldIndex, int newIndex) {
      final list = List<_ProductImage>.from(images.value);
      if (newIndex > oldIndex) newIndex--;
      final item = list.removeAt(oldIndex);
      list.insert(newIndex, item);
      images.value = list;
    }

    // ── Submit ──────────────────────────────────────────────────────────────
    Future<void> submit() async {
      isSubmitting.value = true;

      final commonFields = <String, dynamic>{
        'name_ar': nameAr.text,
        'category': mainCategory.value,
        'clothing_type': subCategory.value,
        'isActive': isActive.value,
        if (priceType.value != 'ask' && price.text.isNotEmpty) ...{
          'price': double.tryParse(price.text),
          'price_type': priceType.value,
        } else ...{
          'price_type': 'ask',
          'price': null,
        },
        if (description.text.isNotEmpty) 'description': description.text,
        if (descriptionShort.text.isNotEmpty)
          'description_short': descriptionShort.text,
        if (selectedColors.value.isNotEmpty)
          'colors': selectedColors.value.join(','),
        if (selectedSizes.value.isNotEmpty)
          'sizes': selectedSizes.value.join(','),
        if (audience.value.dbValue.isNotEmpty) 'audience': audience.value.dbValue,
        if (season.value.isNotEmpty) 'season': season.value,
        if (availabilityNote.text.isNotEmpty)
          'availability_note': availabilityNote.text,
        if (perfumeVolume.text.isNotEmpty)
          'perfume_volume': perfumeVolume.text,
        if (tags.text.isNotEmpty) 'tags': tags.text,
        if (quantity.text.isNotEmpty)
          'quantity': int.tryParse(quantity.text) ?? 0,
      };

      final remoteUrls =
          images.value.where((i) => i.isRemote).map((i) => i.url!).toList();
      final newLocalImages = images.value
          .where((i) => i.isLocal)
          .map((i) => (bytes: i.bytes!, name: i.name ?? 'image.jpg'))
          .toList();

      final result = await ref
          .read(merchantRepositoryProvider)
          .updateProductWithImages(
            productId,
            commonFields,
            existingImageUrls: remoteUrls,
            newImages: newLocalImages,
          );

      if (context.mounted) {
        result.fold(
          (f) {
            debugPrint('Error updating product: ${f.message}');
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text("فشل تحديث المنتج"),
                backgroundColor: Colors.red));
          },
          (_) {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("✅ تم تحديث المنتج بنجاح")));
            context.pop();
          },
        );
      }
      isSubmitting.value = false;
    }

    if (isLoading.value) {
      return const Scaffold(
          body: Center(
              child: CircularProgressIndicator(color: AppColors.primary500)));
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text("تعديل المنتج",
            style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 17.sp,
                color: const Color(0xFF1E293B))),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.close, color: Color(0xFF1E293B)),
        ),
        actions: [
          TextButton(
            onPressed: isSubmitting.value ? null : submit,
            child: isSubmitting.value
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // ── Images Section ──────────────────────────────────────────────
            const _SectionTitle(title: "صور المنتج", icon: HeroIcons.camera),
            SizedBox(height: 8.h),
            Text("اسحب الصور لتغيير ترتيبها • اضغط ✕ لحذف صورة",
                textAlign: TextAlign.right,
                style: GoogleFonts.cairo(
                    fontSize: 11.sp, color: const Color(0xFF94A3B8))),
            SizedBox(height: 12.h),
            _DraggableImageGrid(
              images: images.value,
              onReorder: reorderImages,
              onRemove: removeImage,
              onAdd: images.value.length < 5 ? pickImages : null,
            ),
            SizedBox(height: 25.h),

            // ── Name ────────────────────────────────────────────────────────
            _FormField(
                label: "اسم المنتج *",
                controller: nameAr,
                hint: "مثال: بنطلون كلاسيكي أسود"),
            SizedBox(height: 20.h),

            // ── Status ──────────────────────────────────────────────────────
            _StatusCard(
                isActive: isActive.value,
                onToggle: (val) => isActive.value = val),
            SizedBox(height: 20.h),

            // ── Quantity ────────────────────────────────────────────────────
            _QuantityCard(controller: quantity),
            SizedBox(height: 20.h),

            // ── Category ────────────────────────────────────────────────────
            _CategoryPicker(
              label: "التصنيف",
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
              label: "",
              options: subCategories[mainCategory.value]!,
              selected: subCategory.value,
              onSelected: (val) {
                subCategory.value = val;
                selectedSizes.value = [];
              },
            ),
            SizedBox(height: 25.h),

            // ── Price ───────────────────────────────────────────────────────
            const _SectionTitle(title: "السعر", icon: HeroIcons.currencyDollar),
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
                  hint: "أدخل السعر",
                  keyboardType: TextInputType.number),
            ],
            SizedBox(height: 25.h),

            // ── Colors ──────────────────────────────────────────────────────
            const _SectionTitle(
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

            // ── Sizes ───────────────────────────────────────────────────────
            if (availableSizes.isNotEmpty) ...[
              SizedBox(height: 25.h),
              const _SectionTitle(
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

            // ── Short description ────────────────────────────────────────────
            _FormField(
                label: "وصف قصير",
                controller: descriptionShort,
                hint: "وصف مختصر...",
                maxLength: 100),
            SizedBox(height: 10.h),
            _AdvancedToggle(
                isOpen: showAdvanced.value,
                onToggle: () => showAdvanced.value = !showAdvanced.value),
            if (showAdvanced.value) ...[
              SizedBox(height: 15.h),
              _CategoryPicker(
                label: "الفئة المستهدفة",
                options: TargetAudience.values.map((e) => e.arabicName).toList(),
                selected: audience.value.arabicName,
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
                  hint: "تفاصيل كاملة...",
                  maxLines: 4),
              SizedBox(height: 15.h),
              _FormField(
                  label: "ملاحظة التوفر",
                  controller: availabilityNote,
                  hint: "مثال: متوفر بعدة ألوان..."),
              SizedBox(height: 15.h),
              _FormField(
                  label: "الوسوم 🔍",
                  controller: tags,
                  hint: "رياضي، رجالي، أديداس..."),
            ],
            SizedBox(height: 100.h),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// DRAGGABLE IMAGE GRID with reorder, remove, and add
// ════════════════════════════════════════════════════════════════════════════

class _DraggableImageGrid extends StatelessWidget {
  final List<_ProductImage> images;
  final void Function(int oldIndex, int newIndex) onReorder;
  final void Function(int index) onRemove;
  final VoidCallback? onAdd;

  const _DraggableImageGrid({
    required this.images,
    required this.onReorder,
    required this.onRemove,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (images.isEmpty)
          _AddImageButton(onAdd: onAdd)
        else
          _ReorderableWrap(
            images: images,
            onReorder: onReorder,
            onRemove: onRemove,
            onAdd: onAdd,
          ),
      ],
    );
  }
}

// _ReorderableWrap — wraps images in a scrollable drag list
class _ReorderableWrap extends StatefulWidget {
  final List<_ProductImage> images;
  final void Function(int, int) onReorder;
  final void Function(int) onRemove;
  final VoidCallback? onAdd;

  const _ReorderableWrap({
    required this.images,
    required this.onReorder,
    required this.onRemove,
    this.onAdd,
  });

  @override
  State<_ReorderableWrap> createState() => _ReorderableWrapState();
}

class _ReorderableWrapState extends State<_ReorderableWrap> {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 108.h,
      child: ReorderableListView.builder(
        scrollDirection: Axis.horizontal,
        buildDefaultDragHandles: false,
        onReorder: widget.onReorder,
        itemCount: widget.images.length + (widget.onAdd != null ? 1 : 0),
        itemBuilder: (context, index) {
          // Add button at end
          if (index == widget.images.length) {
            return SizedBox(
              key: const ValueKey('add_btn'),
              width: 90.w,
              child: _AddImageButton(onAdd: widget.onAdd),
            );
          }
          final img = widget.images[index];
          final isFirst = index == 0;
          return ReorderableDragStartListener(
            key: ValueKey('img_$index'),
            index: index,
            child: _ImageTile(
              image: img,
              isFirst: isFirst,
              onRemove: () => widget.onRemove(index),
            ),
          );
        },
      ),
    );
  }
}

class _ImageTile extends StatelessWidget {
  final _ProductImage image;
  final bool isFirst;
  final VoidCallback onRemove;

  const _ImageTile(
      {required this.image, required this.isFirst, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 10.w),
      child: Stack(
        children: [
          // Image
          ClipRRect(
            borderRadius: BorderRadius.circular(12.r),
            child: image.isRemote
                ? Image.network(image.url!,
                    width: 90.w,
                    height: 90.h,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                        width: 90.w,
                        height: 90.h,
                        color: const Color(0xFFF1F5F9),
                        child: const Icon(Icons.broken_image,
                            color: Color(0xFFCBD5E1))))
                : Image.memory(image.bytes!,
                    width: 90.w, height: 90.h, fit: BoxFit.cover),
          ),
          // Main badge
          if (isFirst)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 2.h),
                decoration: BoxDecoration(
                    color: AppColors.primary500,
                    borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(12.r),
                        bottomRight: Radius.circular(12.r))),
                child: Text("رئيسية",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontSize: 9.sp,
                        fontWeight: FontWeight.bold)),
              ),
            ),
          // Remove button
          Positioned(
            top: 4.h,
            right: 4.w,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    shape: BoxShape.circle),
                child: const Icon(Icons.close, size: 13, color: Colors.white),
              ),
            ),
          ),
          // Drag handle indicator at top-left
          Positioned(
            top: 4.h,
            left: 4.w,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  shape: BoxShape.circle),
              child: const Icon(Icons.drag_indicator,
                  size: 13, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddImageButton extends StatelessWidget {
  final VoidCallback? onAdd;
  const _AddImageButton({this.onAdd});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onAdd,
      child: Container(
        width: 90.w,
        height: 90.h,
        decoration: BoxDecoration(
          color: AppColors.primary50,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: AppColors.primary200),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_photo_alternate_rounded,
                size: 28, color: AppColors.primary500),
            SizedBox(height: 4.h),
            Text("إضافة صور",
                style: GoogleFonts.cairo(
                    fontSize: 10.sp,
                    color: AppColors.primary500,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// QUANTITY CARD
// ════════════════════════════════════════════════════════════════════════════

class _QuantityCard extends StatelessWidget {
  final TextEditingController controller;
  const _QuantityCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(15.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          // Increment/Decrement buttons
          Column(
            children: [
              GestureDetector(
                onTap: () {
                  final current = int.tryParse(controller.text) ?? 0;
                  controller.text = (current + 1).toString();
                },
                child: Container(
                  padding: EdgeInsets.all(6.w),
                  decoration: BoxDecoration(
                      color: AppColors.primary500,
                      borderRadius: BorderRadius.circular(8.r)),
                  child: const Icon(Icons.add, size: 16, color: Colors.white),
                ),
              ),
              SizedBox(height: 8.h),
              GestureDetector(
                onTap: () {
                  final current = int.tryParse(controller.text) ?? 0;
                  if (current > 0) controller.text = (current - 1).toString();
                },
                child: Container(
                  padding: EdgeInsets.all(6.w),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8.r)),
                  child: const Icon(Icons.remove,
                      size: 16, color: Color(0xFF64748B)),
                ),
              ),
            ],
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text("الكمية المتوفرة",
                  style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 14.sp,
                      color: const Color(0xFF1E293B))),
              SizedBox(height: 6.h),
              SizedBox(
                width: 120.w,
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                      fontSize: 18.sp, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    hintText: "0",
                    hintStyle: GoogleFonts.cairo(
                        color: const Color(0xFFCBD5E1), fontSize: 18.sp),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.r),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.r),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                  ),
                ),
              ),
              SizedBox(height: 4.h),
              Text("0 = غير محدود",
                  style: GoogleFonts.cairo(
                      fontSize: 10.sp, color: const Color(0xFF94A3B8))),
            ],
          ),
          SizedBox(width: 12.w),
          const HeroIcon(
            HeroIcons.archiveBox,
            color: AppColors.primary500,
            size: 24,
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// REUSED COMPONENTS (from AddProductScreen, adapted)
// ════════════════════════════════════════════════════════════════════════════

class _SectionTitle extends StatelessWidget {
  final String title;
  final HeroIcons icon;
  const _SectionTitle({required this.title, required this.icon});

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
              style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold, fontSize: 14.sp)),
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
            hintStyle: GoogleFonts.cairo(
                color: const Color(0xFFCBD5E1), fontSize: 14.sp),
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

class _StatusCard extends StatelessWidget {
  final bool isActive;
  final Function(bool) onToggle;
  const _StatusCard({required this.isActive, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(15.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Switch.adaptive(
              value: isActive,
              onChanged: onToggle,
              activeTrackColor: const Color(0xFF10B981)),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(isActive ? "المنتج ظاهر للزبائن" : "المنتج مخفي",
                  style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 14.sp,
                      color: const Color(0xFF1E293B))),
              Text(
                  isActive
                      ? "يمكن للزبائن رؤية هذا المنتج"
                      : "لن يظهر هذا المنتج للزبائن",
                  style: GoogleFonts.cairo(
                      fontSize: 11.sp, color: const Color(0xFF64748B))),
            ],
          ),
          SizedBox(width: 12.w),
          HeroIcon(isActive ? HeroIcons.eye : HeroIcons.eyeSlash,
              color:
                  isActive ? const Color(0xFF10B981) : const Color(0xFFEF4444)),
        ],
      ),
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
        if (label.isNotEmpty) ...[
          Text(label,
              style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold, fontSize: 14.sp)),
          SizedBox(height: 10.h),
        ],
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
                        onSelected: (_) => onSelected(opt),
                        selectedColor: AppColors.primary500,
                        backgroundColor: const Color(0xFFF1F5F9),
                        labelStyle: GoogleFonts.cairo(
                            color: selected == opt
                                ? Colors.white
                                : const Color(0xFF64748B),
                            fontWeight: selected == opt
                                ? FontWeight.bold
                                : FontWeight.w600),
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
          label: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                  color: Color(col['hex'] as int),
                  shape: BoxShape.circle,
                  border: col['value'] == 'White'
                      ? Border.all(color: Colors.grey.shade300)
                      : null),
            ),
            SizedBox(width: 8.w),
            Text(col['label'] as String),
          ]),
          selected: isActive,
          onSelected: (_) => onToggle(col['value'] as String),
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
          onSelected: (_) => onToggle(size),
          selectedColor: AppColors.primary500,
          backgroundColor: const Color(0xFFF1F5F9),
          labelStyle: GoogleFonts.cairo(
              color: isActive ? Colors.white : const Color(0xFF64748B),
              fontWeight: FontWeight.bold),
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
