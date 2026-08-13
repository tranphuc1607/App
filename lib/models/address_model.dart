/// Model Address - địa chỉ giao hàng
class Address {
  final int id;
  final String recipientName;
  final String recipientPhone;
  final String street;
  final String? ward;
  final String? district;
  final String city;
  final bool isDefault;
  final String fullAddress;

  const Address({
    required this.id,
    required this.recipientName,
    required this.recipientPhone,
    required this.street,
    this.ward,
    this.district,
    required this.city,
    required this.isDefault,
    required this.fullAddress,
  });

  factory Address.fromJson(Map<String, dynamic> json) {
    return Address(
      id: json['id'] as int,
      recipientName: json['recipientName'] as String,
      recipientPhone: json['recipientPhone'] as String,
      street: json['street'] as String,
      ward: json['ward'] as String?,
      district: json['district'] as String?,
      city: json['city'] as String,
      isDefault: json['isDefault'] as bool? ?? false,
      fullAddress: json['fullAddress'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'recipientName': recipientName,
      'recipientPhone': recipientPhone,
      'street': street,
      'ward': ward,
      'district': district,
      'city': city,
      'isDefault': isDefault,
    };
  }
}
