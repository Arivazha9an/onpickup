// lib/services/parcel_api_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:onpick/network/api_services.dart';

class ParcelApiService {

  /// POST /api/v1/parcel/requests
  static Future<ParcelApiResponse> createParcelRequest({
    required String customerId,
    required ParcelRequestPayload payload,
  }) async {
    try {
      final url = Uri.parse('${ApiServices.parcelSocket}/api/v1/parcel/requests');

      final body = {
        "customerId": customerId,
        "pickup": {
          "address": payload.pickupAddress,
          "location": {
            "type": "Point",
            "coordinates": [payload.pickupLng, payload.pickupLat], // GeoJSON: [lng, lat]
          },
        },
        "drop": {
          "address": payload.dropAddress,
          "location": {
            "type": "Point",
            "coordinates": [payload.dropLng, payload.dropLat],
          },
        },
        "parcelType":    payload.parcelType,
        "weight":        payload.weight,
        "description":   payload.description,
        "vehicleType":   payload.vehicleType,
        "customerPrice": payload.customerPrice,
        "isScheduled":   payload.isScheduled,
        "scheduledFor":  payload.isScheduled && payload.scheduledFor != null
            ? payload.scheduledFor!.toIso8601String()
            : null,
      };

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          // 'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;

        // Response shape:
        // { status, message, data: { request: { requestId, _id, ... } } }
        final requestMap = data['data']?['request'] as Map<String, dynamic>?;
        final requestId  = requestMap?['requestId']?.toString()
            ?? requestMap?['_id']?.toString()
            ?? requestMap?['id']?.toString()
            ?? '';

        return ParcelApiResponse(
          success:   true,
          requestId: requestId,
          data:      data,
        );
      } else {
        final error = jsonDecode(response.body) as Map<String, dynamic>;
        return ParcelApiResponse(
          success: false,
          error:   error['message']?.toString() ??
              'Request failed (${response.statusCode})',
        );
      }
    } catch (e) {
      return ParcelApiResponse(
        success: false,
        error:   'Network error: ${e.toString()}',
      );
    }
  }
}

// ── Payload ───────────────────────────────────────────────────────

class ParcelRequestPayload {
  final String pickupAddress;
  final double pickupLat;
  final double pickupLng;

  final String dropAddress;
  final double dropLat;
  final double dropLng;

  final String parcelType;    // 'documents' | 'electronics' | 'food' | 'clothes' | 'medicine' | 'other'
  final double weight;        // kg
  final String description;   // from comment field
  final String vehicleType;   // 'bike' | 'auto' | 'car'
  final double customerPrice; // offered fare

  final bool      isScheduled;
  final DateTime? scheduledFor;

  const ParcelRequestPayload({
    required this.pickupAddress,
    required this.pickupLat,
    required this.pickupLng,
    required this.dropAddress,
    required this.dropLat,
    required this.dropLng,
    required this.parcelType,
    required this.weight,
    required this.description,
    required this.vehicleType,
    required this.customerPrice,
    required this.isScheduled,
    this.scheduledFor,
  });
}

// ── Response ──────────────────────────────────────────────────────

class ParcelApiResponse {
  final bool                    success;
  final String?                 requestId;
  final String?                 error;
  final Map<String, dynamic>?   data;

  const ParcelApiResponse({
    required this.success,
    this.requestId,
    this.error,
    this.data,
  });
}