// lib/core/utils/cancellation_policy.dart
class CancellationPolicy {
  /// Check if an order can be cancelled based on its current status
  static bool canCancel(String status) {
    return status == 'pending' || status == 'confirmed';
  }

  /// Get cancellation policy message based on order status
  static String getPolicyMessage(String status) {
    switch (status) {
      case 'pending':
      case 'confirmed':
        return 'يمكنك إلغاء الطلب في هذه المرحلة وسيتم استرجاع المبلغ كاملاً';
      case 'processing':
        return 'لا يمكن إلغاء الطلب لأنه قيد التحضير. يرجى التواصل مع المتجر';
      case 'shipped':
        return 'لا يمكن إلغاء الطلب لأنه تم شحنه بالفعل';
      case 'delivered':
        return 'لا يمكن إلغاء الطلب لأنه تم توصيله بالفعل';
      case 'cancelled':
        return 'هذا الطلب ملغي بالفعل';
      default:
        return 'لا يمكن إلغاء هذا الطلب';
    }
  }

  /// Common cancellation reasons
  static List<String> getCancellationReasons() {
    return [
      'تغيير في الطلب',
      'وجدت منتج أفضل',
      'طلبت بالخطأ',
      'تأخر في التوصيل',
      'لم أعد بحاجة للمنتج',
      'سبب آخر',
    ];
  }
}
