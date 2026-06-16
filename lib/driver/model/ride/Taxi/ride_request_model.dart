class RideRequestModel {
  final String requestId;
  final int offeredFare;
  final int expiresIn;
  final Map pickup;
  final Map drop;

  RideRequestModel({
    required this.requestId,
    required this.offeredFare,
    required this.expiresIn,
    required this.pickup,
    required this.drop,
  });

  factory RideRequestModel.fromJson(Map json) {
    return RideRequestModel(
      requestId: json["requestId"],
      offeredFare: json["offeredFare"],
      expiresIn: json["expiresIn"],
      pickup: json["pickup"],
      drop: json["drop"],
    );
  }
}

Map<String, dynamic> mapApiToScreenData(Map apiData, int expiresIn) {
  return {
    "requestId": apiData["requestId"],
    "offeredFare": apiData["customerOfferedFare"] ?? 0,
    "expiresIn": expiresIn,

    /// KEEP SAME KEYS AS DUMMY (VERY IMPORTANT)
    "pickup": {
      "address": apiData["pickup"]["address"],
      "location": {"coordinates": apiData["pickup"]["location"]["coordinates"]},
    },

    /// API uses "destination" → screen expects "drop"
    "drop": {
      "address": apiData["destination"]["address"],
      "location": {
        "coordinates": apiData["destination"]["location"]["coordinates"],
      },
    },
  };
}

