class RideEndModel {
  final String rideId;
  final String driverId;
  final String dropoffLat;
  final String dropoffLng;
  final String dropoffAddress;
  // final String dropoffTime;
  // final String dropoffImage;
  // final String dropoffImageId;
  // final String dropoffImageCaption;
  // final String dropoffImageCaptionId;

  RideEndModel({
    required this.rideId,
    required this.driverId,
    required this.dropoffLat,
    required this.dropoffLng,
    required this.dropoffAddress,
    // required this.dropoffTime,
    // required this.dropoffImage,
    // required this.dropoffImageId,
    // required this.dropoffImageCaption,
    // required this.dropoffImageCaptionId,
  });

  Map<String, dynamic> toJson() {
    return {
      "rideId": rideId,
      "driverId": driverId,
      "actualDistance": dropoffLat,
      "actualDuration": dropoffLng,
      "finalLocation": {
        "type": "Point",
        "coordinates": [dropoffLng, dropoffLat],
      },
      // "dropoffTime": dropoffTime,
      // "dropoffImage": dropoffImage,
      // "dropoffImageId": dropoffImageId,
      // "dropoffImageCaption": dropoffImageCaption,
      // "dropoffImageCaptionId": dropoffImageCaptionId,



    
    };
  }
}