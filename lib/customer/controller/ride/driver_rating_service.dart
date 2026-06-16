import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';

class DriverRatingService {
  static Future<void> submitRating({
    required String driverId,
    required String orderId,
    required String customerId,
    required int rating,
    required String review,
    List<String>? tags,
  }) async {
    final response = await AppConfig.post(
      ApiServices.user,
      "/api/v1/ratings/$driverId",
      body: {
        "orderId": orderId,
        "customerId": customerId,
        "rating": rating,
        "review": review,
        "tags": tags ?? [],
      },
    );

    AppConfig.handleResponse(response);
  }
}
