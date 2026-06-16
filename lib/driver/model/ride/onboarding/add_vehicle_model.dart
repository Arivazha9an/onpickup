class VehicleModel {
  final String vehicleType;
  final String vehicleNumber;
  final String vehicleModel;
  final String vehicleMake;
  final int vehicleYear;
  final String vehicleColor;
  //final String insuranceExpiry;
  final String frontimage;
  final String backimage;
  final String interiorimage;
  final String numberPlateImage;
  final String noOfSeats;

  VehicleModel({
    required this.vehicleType,
    required this.vehicleNumber,
    required this.vehicleModel,
    required this.vehicleMake,
    required this.vehicleYear,
    required this.vehicleColor,
  //  required this.insuranceExpiry,
    required this.frontimage,
    required this.backimage,
    required this.interiorimage,
    required this.numberPlateImage,
    required this.noOfSeats,
  });

  Map<String, dynamic> toJson() {
    return {
      "vehicleType": vehicleType,
      "vehicleNumber": vehicleNumber,
      "vehicleModel": vehicleModel,
      "vehicleMake": vehicleMake,
      "vehicleYear": vehicleYear,
      "vehicleColor": vehicleColor,
     // "insuranceExpiry": insuranceExpiry,
      "vehicleFrontImageId": frontimage,
      "vehicleBackImageId": backimage,
      "vehicleInteriorImageId": interiorimage,
      "numberPlateImageId": numberPlateImage,
      "noOfSeats": noOfSeats,
    };
  }
}
