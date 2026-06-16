import 'package:onpick/network/app_config.dart';
import 'package:onpick/network/api_services.dart';

class UserAddressService {

static Future<List<UserAddress>> getAddresses() async {
    final res = await AppConfig.get(
      ApiServices.auth,
      '/api/v1/users/me/addresses',
    );

    final raw = res.data['data'];

    // If empty object {}
    if (raw == null || (raw is Map && raw.isEmpty)) {
      return [];
    }

    // If list
    if (raw is List) {
      return raw.map((e) => UserAddress.fromJson(e)).toList();
    }

    // If single object
    if (raw is Map<String, dynamic>) {
      return [UserAddress.fromJson(raw)];
    }

    return [];
  }

  static Future<void> addAddress(UserAddress address) async {
    await AppConfig.post(
      ApiServices.auth,
      '/api/v1/users/me/addresses',
      body: {
        "line1": address.line1,
        "line2": address.line2,
        "latitude": address.latitude,
        "longitude": address.longitude,
        "city": address.city,
        "state": address.state,
        "postal_code": address.pinCode,
        "country": address.country,
        "type": address.type,
      },
    );
  
  }
}

class UserAddress {
  final String line1;
  final String line2;
  final double latitude;
  final double longitude;
  final String city;
  final String state;
  final String pinCode;
  final String country;
  final String type;

  UserAddress({
    required this.line1,
    required this.line2,
    required this.latitude,
    required this.longitude,
    required this.city,
    required this.state,
    required this.pinCode,
    required this.country,
    required this.type,
  });

  factory UserAddress.fromJson(Map<String, dynamic> json) {
    return UserAddress(
      line1: json['line1'] ?? '',
      line2: json['line2'] ?? '',
      city: json['city'] ?? '',
      state: json['state'] ?? '',
      pinCode: json['postal_code']?.toString() ?? '',
      country: json['country'] ?? '',
      type: json['type'] ?? '',
      latitude: _parseDouble(json['latitude']),
      longitude: _parseDouble(json['longitude']),
    );
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}
