import 'package:dio/dio.dart';

import '../network/api_services.dart';

class PlacesService {
  static const String _apiKey = ApiServices.googleMapsApiKey;

  static final Dio _dio = Dio();

  static Future<List<dynamic>> getSuggestions(String input) async {
    final response = await _dio.get(
      "https://maps.googleapis.com/maps/api/place/autocomplete/json",
      queryParameters: {
        "input": input,
        "key": _apiKey,
        "components": "country:in|country:jm", // India + Jamaica
      },
    );

    print("PLACES RESPONSE 👉 ${response.data}");

    return response.data["predictions"] ?? [];
  }

  static Future<Map<String, dynamic>> getPlaceDetails(String placeId) async {
    final response = await _dio.get(
      "https://maps.googleapis.com/maps/api/place/details/json",
      queryParameters: {"place_id": placeId, "key": _apiKey},
    );

    return response.data["result"];
  }
}
