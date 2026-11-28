class AppConfig {
  const AppConfig({
    this.shippingThreshold = 50,
    this.shippingFee = 5,
    this.maxCodTotal = 2000,
    this.currency = 'USD',
    this.deliveryDaysMin = 3,
    this.deliveryDaysMax = 5,
    this.supportPhone = '',
    this.supportEmail = '',
    this.termsUrl = '',
    this.privacyUrl = '',
  });

  final double shippingThreshold;
  final double shippingFee;
  final double maxCodTotal;
  final String currency;
  final int deliveryDaysMin;
  final int deliveryDaysMax;
  final String supportPhone;
  final String supportEmail;
  final String termsUrl;
  final String privacyUrl;

  bool get isValid =>
      shippingThreshold.isFinite &&
      shippingThreshold >= 0 &&
      shippingFee.isFinite &&
      shippingFee >= 0 &&
      maxCodTotal.isFinite &&
      maxCodTotal > 0 &&
      currency.trim().isNotEmpty &&
      currency.length <= 5 &&
      deliveryDaysMin >= 1 &&
      deliveryDaysMax >= deliveryDaysMin &&
      deliveryDaysMax <= 365;

  factory AppConfig.fromMap(Map<String, dynamic> data) => AppConfig(
    shippingThreshold: (data['shippingThreshold'] as num?)?.toDouble() ?? 50,
    shippingFee: (data['shippingFee'] as num?)?.toDouble() ?? 5,
    maxCodTotal: (data['maxCodTotal'] as num?)?.toDouble() ?? 2000,
    currency: data['currency'] as String? ?? 'USD',
    deliveryDaysMin: (data['deliveryDaysMin'] as num?)?.toInt() ?? 3,
    deliveryDaysMax: (data['deliveryDaysMax'] as num?)?.toInt() ?? 5,
    supportPhone: data['supportPhone'] as String? ?? '',
    supportEmail: data['supportEmail'] as String? ?? '',
    termsUrl: data['termsUrl'] as String? ?? '',
    privacyUrl: data['privacyUrl'] as String? ?? '',
  );

  Map<String, Object?> toMap() => {
    'shippingThreshold': shippingThreshold,
    'shippingFee': shippingFee,
    'maxCodTotal': maxCodTotal,
    'currency': currency,
    'deliveryDaysMin': deliveryDaysMin,
    'deliveryDaysMax': deliveryDaysMax,
    'supportPhone': supportPhone,
    'supportEmail': supportEmail,
    'termsUrl': termsUrl,
    'privacyUrl': privacyUrl,
  };
}
