class SavedAddress {
  const SavedAddress({
    required this.label,
    required this.fullName,
    required this.phone,
    required this.street,
    required this.city,
    required this.postalCode,
  });

  final String label;
  final String fullName;
  final String phone;
  final String street;
  final String city;
  final String postalCode;

  Map<String, Object?> toMap() => {
    'label': label,
    'fullName': fullName,
    'phone': phone,
    'street': street,
    'city': city,
    'postalCode': postalCode,
  };

  factory SavedAddress.fromMap(Map<String, dynamic> data) => SavedAddress(
    label: data['label'] as String? ?? '',
    fullName: data['fullName'] as String? ?? '',
    phone: data['phone'] as String? ?? '',
    street: data['street'] as String? ?? '',
    city: data['city'] as String? ?? '',
    postalCode: data['postalCode'] as String? ?? '',
  );
}
