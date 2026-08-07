/// How many AI Credits a given RevenueCat/store product grants, plus the
/// display name/description shown in the app. Read from the `credit_packs`
/// table - RevenueCat/the store only ever provide the *price* (that part
/// always has to match what's configured in App Store Connect/Play
/// Console), everything else shown to the user is controlled here so it
/// can be changed without a store resubmission.
class CreditPack {
  final String productId;
  final int credits;
  final bool isActive;
  final int sortOrder;
  final String? name;
  final String? description;

  const CreditPack({
    required this.productId,
    required this.credits,
    this.isActive = true,
    this.sortOrder = 0,
    this.name,
    this.description,
  });

  factory CreditPack.fromMap(Map<String, dynamic> map) {
    return CreditPack(
      productId: map['product_id'] as String,
      credits: (map['credits'] as num?)?.toInt() ?? 0,
      isActive: map['is_active'] as bool? ?? true,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      name: map['name'] as String?,
      description: map['description'] as String?,
    );
  }
}