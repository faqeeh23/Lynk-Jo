import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/theme/app_colors.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'presentation/providers/admin_repository_provider.dart';
import 'providers/notifications_provider.dart';

class AdminNotificationsScreen extends HookConsumerWidget {
  const AdminNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final titleController = useTextEditingController();
    final bodyController = useTextEditingController();
    final userIdController = useTextEditingController();
    final actionIdController = useTextEditingController();

    final selectedTarget = useState('all');
    final selectedAction = useState<String?>(null);
    final isSending = useState(false);
    final showHistory = useState(false);

    // Load history via provider
    final historyAsync = ref.watch(notificationHistoryProvider);
    Future<void> loadHistory() async {
      ref.invalidate(notificationHistoryProvider);
    }

    // Send notification
    Future<void> sendNotification() async {
      if (titleController.text.trim().isEmpty ||
          bodyController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('يرجى إدخال العنوان والمحتوى', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.errorColor,
          ),
        );
        return;
      }

      if (selectedTarget.value == 'user' &&
          userIdController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('يرجى إدخال معرف المستخدم', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.errorColor,
          ),
        );
        return;
      }

      // Confirm dialog
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
            title: Text('تأكيد الإرسال',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            content: Text(
              'سيتم إرسال الإشعار إلى ${_targetLabel(selectedTarget.value)}. هل أنت متأكد؟',
              style: GoogleFonts.cairo(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('إلغاء',
                    style: GoogleFonts.cairo(color: AppColors.neutral500)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
                child: Text('إرسال',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      );

      if (confirmed != true) return;

      isSending.value = true;
      try {
        final payload = <String, dynamic>{
          'title': titleController.text.trim(),
          'body': bodyController.text.trim(),
          'target': selectedTarget.value,
        };

        if (selectedTarget.value == 'user') {
          payload['user_id'] = userIdController.text.trim();
        }
        if (selectedAction.value != null) {
          payload['action_type'] = selectedAction.value!;
          if (actionIdController.text.trim().isNotEmpty) {
            payload['action_id'] = actionIdController.text.trim();
          }
        }

        final success =
            await ref.read(sendNotificationProvider.notifier).send(payload);

        if (!context.mounted) return;
        if (success) {
          final msg =
              ref.read(sendNotificationProvider).successMessage ?? 'تم الإرسال';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ $msg', style: GoogleFonts.cairo()),
              backgroundColor: AppColors.successColor,
            ),
          );
          titleController.clear();
          bodyController.clear();
          userIdController.clear();
          actionIdController.clear();
          selectedAction.value = null;
        } else {
          final errMsg = ref.read(sendNotificationProvider).error ??
              'فشل في الإرسال';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errMsg, style: GoogleFonts.cairo()),
              backgroundColor: AppColors.warningColor,
            ),
          );
        }
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ: $e', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.errorColor,
          ),
        );
      } finally {
        isSending.value = false;
      }
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: Column(
          children: [
            // ═══════════════════════════════════════════
            // GRADIENT HEADER
            // ═══════════════════════════════════════════
            Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 16,
                bottom: 16.h,
                left: 20.w,
                right: 20.w,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF6366F1),
                    Color(0xFF8B5CF6),
                    Color(0xFFA855F7),
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_forward,
                          color: Colors.white, size: 20),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      'إرسال الإشعارات',
                      style: GoogleFonts.cairo(
                        fontSize: 20.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  // Toggle History
                  GestureDetector(
                    onTap: () {
                      showHistory.value = !showHistory.value;
                      if (showHistory.value) loadHistory();
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 12.w, vertical: 6.h),
                      decoration: BoxDecoration(
                        color: Colors.white
                            .withValues(alpha: showHistory.value ? 0.3 : 0.15),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HeroIcon(
                            showHistory.value
                                ? HeroIcons.pencilSquare
                                : HeroIcons.clock,
                            color: Colors.white,
                            size: 16,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            showHistory.value ? 'إرسال' : 'السجل',
                            style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ═══════════════════════════════════════════
            // CONTENT
            // ═══════════════════════════════════════════
            Expanded(
              child: showHistory.value
                  ? _HistoryView(
                      history: historyAsync.value ?? const [],
                      isLoading: historyAsync.isLoading,
                      onRefresh: loadHistory,
                    )
                  : SingleChildScrollView(
                      padding: EdgeInsets.all(20.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ─── Title Field ───
                          const _SectionLabel(label: 'عنوان الإشعار'),
                          SizedBox(height: 8.h),
                          _StyledTextField(
                            controller: titleController,
                            hint: 'مثال: 🎉 عرض خاص!',
                            icon: HeroIcons.chatBubbleBottomCenter,
                            maxLines: 1,
                            maxLength: 50,
                          ),

                          SizedBox(height: 20.h),

                          // ─── Body Field ───
                          const _SectionLabel(label: 'محتوى الإشعار'),
                          SizedBox(height: 8.h),
                          _StyledTextField(
                            controller: bodyController,
                            hint: 'اكتب تفاصيل الإشعار هنا...',
                            icon: HeroIcons.document,
                            maxLines: 3,
                            maxLength: 150,
                          ),

                          SizedBox(height: 24.h),

                          // ─── Target Selector ───
                          const _SectionLabel(label: 'الفئة المستهدفة'),
                          SizedBox(height: 10.h),
                          _TargetSelector(
                            selected: selectedTarget.value,
                            onChanged: (v) => selectedTarget.value = v,
                          ),

                          // ─── User ID (conditional) ───
                          if (selectedTarget.value == 'user') ...[
                            SizedBox(height: 16.h),
                            _StyledTextField(
                              controller: userIdController,
                              hint: 'معرف المستخدم (User ID)',
                              icon: HeroIcons.user,
                              maxLines: 1,
                            ),
                          ],

                          SizedBox(height: 24.h),

                          // ─── Action Type ───
                          const _SectionLabel(
                              label: 'الإجراء عند الضغط (اختياري)'),
                          SizedBox(height: 10.h),
                          _ActionSelector(
                            selected: selectedAction.value,
                            onChanged: (v) => selectedAction.value = v,
                          ),

                          // ─── Action ID (conditional) ───
                          if (selectedAction.value != null &&
                              selectedAction.value != 'promo') ...[
                            SizedBox(height: 16.h),
                            _SearchableActionField(
                              actionType: selectedAction.value!,
                              onSelected: (id, name) {
                                actionIdController.text = id;
                              },
                            ),
                          ],
                          if (selectedAction.value == 'promo') ...[
                            SizedBox(height: 16.h),
                            _StyledTextField(
                              controller: actionIdController,
                              hint: 'رابط أو معرف العرض',
                              icon: HeroIcons.link,
                              maxLines: 1,
                            ),
                          ],

                          SizedBox(height: 32.h),

                          // ─── Send Button ───
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed:
                                  isSending.value ? null : sendNotification,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF6366F1),
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: const Color(0xFF6366F1)
                                    .withValues(alpha: 0.5),
                                elevation: 4,
                                shadowColor: const Color(0xFF6366F1)
                                    .withValues(alpha: 0.4),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16.r)),
                              ),
                              child: isSending.value
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2.5),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const HeroIcon(HeroIcons.paperAirplane,
                                            color: Colors.white, size: 22),
                                        SizedBox(width: 10.w),
                                        Text(
                                          'إرسال الإشعار',
                                          style: GoogleFonts.cairo(
                                            fontSize: 16.sp,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),

                          SizedBox(height: 20.h),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  static String _targetLabel(String target) {
    switch (target) {
      case 'all':
        return 'جميع المستخدمين';
      case 'stores':
        return 'أصحاب المتاجر';
      case 'buyers':
        return 'المشترين';
      case 'user':
        return 'مستخدم محدد';
      default:
        return target;
    }
  }
}

// ═══════════════════════════════════════════════════════════════
// SECTION LABEL
// ═══════════════════════════════════════════════════════════════

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: GoogleFonts.cairo(
        fontSize: 14.sp,
        fontWeight: FontWeight.w700,
        color: AppColors.neutral700,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// STYLED TEXT FIELD
// ═══════════════════════════════════════════════════════════════

class _StyledTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final HeroIcons icon;
  final int maxLines;
  final int? maxLength;

  const _StyledTextField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.maxLines = 1,
    this.maxLength,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        maxLength: maxLength,
        textDirection: TextDirection.rtl,
        style: GoogleFonts.cairo(fontSize: 14.sp, color: AppColors.neutral800),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              GoogleFonts.cairo(fontSize: 13.sp, color: AppColors.neutral400),
          prefixIcon: Padding(
            padding: EdgeInsets.all(12.w),
            child: HeroIcon(icon, size: 20, color: const Color(0xFF6366F1)),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16.r),
            borderSide: const BorderSide(color: AppColors.neutral200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16.r),
            borderSide: const BorderSide(color: AppColors.neutral200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16.r),
            borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
          ),
          contentPadding:
              EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// TARGET SELECTOR
// ═══════════════════════════════════════════════════════════════

class _TargetSelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _TargetSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final targets = [
      {'value': 'all', 'label': 'الجميع', 'icon': HeroIcons.userGroup},
      {
        'value': 'stores',
        'label': 'أصحاب المتاجر',
        'icon': HeroIcons.buildingStorefront
      },
      {'value': 'buyers', 'label': 'المشترين', 'icon': HeroIcons.shoppingBag},
      {'value': 'user', 'label': 'مستخدم محدد', 'icon': HeroIcons.user},
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: targets.map((t) {
        final isSelected = selected == t['value'];
        return GestureDetector(
          onTap: () => onChanged(t['value'] as String),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF6366F1) : Colors.white,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color:
                    isSelected ? const Color(0xFF6366F1) : AppColors.neutral200,
                width: 1.5,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      )
                    ]
                  : [],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                HeroIcon(
                  t['icon'] as HeroIcons,
                  size: 16,
                  color: isSelected ? Colors.white : AppColors.neutral500,
                ),
                SizedBox(width: 6.w),
                Text(
                  t['label'] as String,
                  style: GoogleFonts.cairo(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.neutral700,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// ACTION SELECTOR
// ═══════════════════════════════════════════════════════════════

class _ActionSelector extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onChanged;

  const _ActionSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final actions = [
      {'value': null, 'label': 'لا شيء', 'icon': HeroIcons.noSymbol},
      {'value': 'product', 'label': 'منتج', 'icon': HeroIcons.cube},
      {'value': 'store', 'label': 'متجر', 'icon': HeroIcons.buildingStorefront},
      {'value': 'promo', 'label': 'عروض', 'icon': HeroIcons.fire},
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: actions.map((a) {
        final isSelected = selected == a['value'];
        return GestureDetector(
          onTap: () => onChanged(a['value'] as String?),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF10B981) : Colors.white,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color:
                    isSelected ? const Color(0xFF10B981) : AppColors.neutral200,
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                HeroIcon(
                  a['icon'] as HeroIcons,
                  size: 16,
                  color: isSelected ? Colors.white : AppColors.neutral500,
                ),
                SizedBox(width: 6.w),
                Text(
                  a['label'] as String,
                  style: GoogleFonts.cairo(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.neutral700,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// SEARCHABLE ACTION FIELD (Product/Store autocomplete)
// ═══════════════════════════════════════════════════════════════

class _SearchableActionField extends StatefulWidget {
  final String actionType; // "product" or "store"
  final void Function(String id, String name) onSelected;

  const _SearchableActionField({
    required this.actionType,
    required this.onSelected,
  });

  @override
  State<_SearchableActionField> createState() => _SearchableActionFieldState();
}

class _SearchableActionFieldState extends State<_SearchableActionField> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  List<Map<String, dynamic>> _results = [];
  bool _isSearching = false;
  String? _selectedName;
  // Simple debounce
  DateTime _lastSearch = DateTime.now();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.trim().length < 2) {
      setState(() => _results = []);
      return;
    }

    final now = DateTime.now();
    _lastSearch = now;

    // Debounce: wait 400ms
    await Future.delayed(const Duration(milliseconds: 400));
    if (_lastSearch != now) return;
    if (!mounted) return;

    setState(() => _isSearching = true);

    try {
      final container = ProviderScope.containerOf(context);
      final repo = container.read(adminRepositoryProvider);

      if (widget.actionType == 'product') {
        final result = await repo.searchProducts(query);
        result.fold(
          (f) => debugPrint('Search error: ${f.message}'),
          (data) => setState(() => _results = data),
        );
      } else if (widget.actionType == 'store') {
        final result = await repo.searchStores(query);
        result.fold(
          (f) => debugPrint('Search error: ${f.message}'),
          (data) => setState(() => _results = data),
        );
      }
    } catch (e) {
      debugPrint('Search error: $e');
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isProduct = widget.actionType == 'product';
    final hint = isProduct ? 'ابحث عن منتج...' : 'ابحث عن متجر...';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Selected item badge
        if (_selectedName != null)
          Container(
            margin: EdgeInsets.only(bottom: 8.h),
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(
                  color: const Color(0xFF10B981).withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const HeroIcon(HeroIcons.checkCircle,
                    size: 16, color: Color(0xFF10B981)),
                SizedBox(width: 6.w),
                Flexible(
                  child: Text(
                    _selectedName!,
                    style: GoogleFonts.cairo(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF10B981)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(width: 6.w),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedName = null;
                      _controller.clear();
                    });
                    widget.onSelected('', '');
                  },
                  child: const HeroIcon(HeroIcons.xMark,
                      size: 14, color: Color(0xFF10B981)),
                ),
              ],
            ),
          ),

        // Search input
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            textDirection: TextDirection.rtl,
            style: GoogleFonts.cairo(fontSize: 14.sp, color: AppColors.neutral800),
            onChanged: _search,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle:
                  GoogleFonts.cairo(fontSize: 13.sp, color: AppColors.neutral400),
              prefixIcon: Padding(
                padding: EdgeInsets.all(12.w),
                child: _isSearching
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Color(0xFF6366F1)))
                    : const HeroIcon(
                        HeroIcons.magnifyingGlass,
                        size: 20,
                        color: Color(0xFF6366F1),
                      ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16.r),
                borderSide: const BorderSide(color: AppColors.neutral200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16.r),
                borderSide: const BorderSide(color: AppColors.neutral200),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16.r),
                borderSide:
                    const BorderSide(color: Color(0xFF6366F1), width: 1.5),
              ),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
            ),
          ),
        ),

        // Results dropdown
        if (_results.isNotEmpty)
          Container(
            margin: EdgeInsets.only(top: 4.h),
            constraints: const BoxConstraints(maxHeight: 240),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: AppColors.neutral200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: _results.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: AppColors.neutral100),
              itemBuilder: (context, index) {
                final item = _results[index];
                return ListTile(
                  dense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 14.w, vertical: 2.h),
                  leading: item['image']?.toString().isNotEmpty == true
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8.r),
                          child: Image.network(
                            item['image'],
                            width: 40,
                            height: 40,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.neutral100,
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: HeroIcon(
                                isProduct
                                    ? HeroIcons.cube
                                    : HeroIcons.buildingStorefront,
                                size: 20,
                                color: AppColors.neutral400,
                              ),
                            ),
                          ),
                        )
                      : null,
                  title: Text(
                    item['name'] ?? '',
                    style: GoogleFonts.cairo(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.neutral800),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: isProduct && item['price']?.isNotEmpty == true
                      ? Text(
                          '${item['price']} د.أ',
                          style: GoogleFonts.cairo(
                              fontSize: 11.sp, color: AppColors.neutral500),
                        )
                      : null,
                  onTap: () {
                    final id = item['id'] ?? '';
                    final name = item['name'] ?? '';
                    setState(() {
                      _selectedName = name;
                      _results = [];
                      _controller.clear();
                    });
                    _focusNode.unfocus();
                    widget.onSelected(id, name);
                  },
                );
              },
            ),
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// HISTORY VIEW
// ═══════════════════════════════════════════════════════════════

class _HistoryView extends StatelessWidget {
  final List<dynamic> history;
  final bool isLoading;
  final VoidCallback onRefresh;

  const _HistoryView({
    required this.history,
    required this.isLoading,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF6366F1)),
      );
    }

    if (history.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: HeroIcon(HeroIcons.bellSlash,
                    size: 50, color: Color(0xFFCBD5E1)),
              ),
            ),
            SizedBox(height: 16.h),
            Text('لم يتم إرسال إشعارات بعد',
                style: GoogleFonts.cairo(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.neutral700)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      color: const Color(0xFF6366F1),
      child: ListView.builder(
        padding: EdgeInsets.all(20.w),
        itemCount: history.length,
        itemBuilder: (context, index) {
          final item = history[index] as Map<String, dynamic>;
          return _HistoryCard(item: item);
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// HISTORY CARD
// ═══════════════════════════════════════════════════════════════

class _HistoryCard extends StatelessWidget {
  final Map<String, dynamic> item;

  const _HistoryCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final sentCount = item['sent_count'] ?? 0;
    final totalTargeted = item['total_targeted'] ?? 0;
    final targetLabel = item['target_label'] ?? item['target'] ?? '';
    final createdAt = item['created_at']?.toString() ?? '';

    // Parse date
    String formattedDate = '';
    try {
      final dt = DateTime.parse(createdAt);
      formattedDate =
          '${dt.day}/${dt.month}/${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      formattedDate = createdAt;
    }

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title + Badge
          Row(
            children: [
              Expanded(
                child: Text(
                  item['title']?.toString() ?? '',
                  style: GoogleFonts.cairo(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.neutral900,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding:
                    EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  '$sentCount/$totalTargeted',
                  style: GoogleFonts.cairo(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF6366F1),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          // Body
          Text(
            item['body']?.toString() ?? '',
            style: GoogleFonts.cairo(
                fontSize: 13.sp, color: AppColors.neutral600, height: 1.4),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 10.h),
          // Footer
          Row(
            children: [
              const HeroIcon(HeroIcons.userGroup,
                  size: 14, color: Color(0xFF94A3B8)),
              SizedBox(width: 4.w),
              Text(targetLabel,
                  style: GoogleFonts.cairo(
                      fontSize: 11.sp, color: const Color(0xFF94A3B8))),
              const Spacer(),
              const HeroIcon(HeroIcons.clock,
                  size: 14, color: Color(0xFF94A3B8)),
              SizedBox(width: 4.w),
              Text(formattedDate,
                  style: GoogleFonts.cairo(
                      fontSize: 11.sp, color: const Color(0xFF94A3B8))),
            ],
          ),
        ],
      ),
    );
  }
}
