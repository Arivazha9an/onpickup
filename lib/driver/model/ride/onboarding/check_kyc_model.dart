class UserResponse {
  final String status;
  final String message;
  final UserData data;

  UserResponse({
    required this.status,
    required this.message,
    required this.data,
  });

  factory UserResponse.fromJson(Map<String, dynamic> json) {
    return UserResponse(
      status: json['status'],
      message: json['message'],
      data: UserData.fromJson(json['data']),
    );
  }
}

class UserData {
  final String id;
  final String email;
  final String phone;
  final String status;
  final dynamic profile;
  final List<Role> roles;
  final List<Address> addresses;
  final List<dynamic> kycDocuments;
  final Vehicles vehicles;
  final OnboardingStatus onboardingStatus;

  UserData({
    required this.id,
    required this.email,
    required this.phone,
    required this.status,
    this.profile,
    required this.roles,
    required this.addresses,
    required this.kycDocuments,
    required this.vehicles,
    required this.onboardingStatus,
  });

  factory UserData.fromJson(Map<String, dynamic> json) {
    return UserData(
      id: json['id'],
      email: json['email'],
      phone: json['phone'],
      status: json['status'],
      profile: json['profile'],
      roles: (json['roles'] as List).map((e) => Role.fromJson(e)).toList(),
      addresses: (json['addresses'] as List)
          .map((e) => Address.fromJson(e))
          .toList(),
      kycDocuments: json['kyc_documents'] ?? [],
      vehicles: Vehicles.fromJson(json['vehicles']),
      onboardingStatus: OnboardingStatus.fromJson(json['onboarding_status']),
    );
  }
}

class Role {
  final String role;
  final String status;

  Role({required this.role, required this.status});

  factory Role.fromJson(Map<String, dynamic> json) {
    return Role(role: json['role'], status: json['status']);
  }
}

class Address {
  final String id;
  final String userId;
  final String type;
  final String line1;
  final String line2;
  final String city;
  final String state;
  final String postalCode;
  final String country;
  final String latitude;
  final String longitude;
  final bool isDefault;
  final String createdAt;
  final String updatedAt;
  final dynamic deletedAt;

  Address({
    required this.id,
    required this.userId,
    required this.type,
    required this.line1,
    required this.line2,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.country,
    required this.latitude,
    required this.longitude,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  factory Address.fromJson(Map<String, dynamic> json) {
    return Address(
      id: json['id'],
      userId: json['user_id'],
      type: json['type'],
      line1: json['line1'],
      line2: json['line2'],
      city: json['city'],
      state: json['state'],
      postalCode: json['postal_code'],
      country: json['country'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      isDefault: json['is_default'],
      createdAt: json['createdAt'],
      updatedAt: json['updatedAt'],
      deletedAt: json['deletedAt'],
    );
  }
}

class Vehicles {
  final List<dynamic> vehicle;
  final bool vehicleRegistered;
  final bool vehicleVerified;
  final bool vehicleActive;

  Vehicles({
    required this.vehicle,
    required this.vehicleRegistered,
    required this.vehicleVerified,
    required this.vehicleActive,
  });

  factory Vehicles.fromJson(Map<String, dynamic> json) {
    return Vehicles(
      vehicle: json['vehicle'] ?? [],
      vehicleRegistered: json['vehicleRegistered'],
      vehicleVerified: json['vehicleVerified'],
      vehicleActive: json['vehicleActive'],
    );
  }
}

class OnboardingStatus {
  final DriverOnboarding driver;

  OnboardingStatus({required this.driver});

  factory OnboardingStatus.fromJson(Map<String, dynamic> json) {
    return OnboardingStatus(driver: DriverOnboarding.fromJson(json['driver']));
  }
}

class DriverOnboarding {
  final int percentage;
  final int completedSteps;
  final int totalSteps;
  final bool isCompleted;
  final List<String> pendingSteps;
  final List<OnboardingStep> steps;

  DriverOnboarding({
    required this.percentage,
    required this.completedSteps,
    required this.totalSteps,
    required this.isCompleted,
    required this.pendingSteps,
    required this.steps,
  });

  factory DriverOnboarding.fromJson(Map<String, dynamic> json) {
    return DriverOnboarding(
      percentage: json['percentage'],
      completedSteps: json['completed_steps'],
      totalSteps: json['total_steps'],
      isCompleted: json['is_completed'],
      pendingSteps: List<String>.from(json['pending_steps']),
      steps: (json['steps'] as List)
          .map((e) => OnboardingStep.fromJson(e))
          .toList(),
    );
  }
}

class OnboardingStep {
  final String key;
  final bool completed;

  OnboardingStep({required this.key, required this.completed});

  factory OnboardingStep.fromJson(Map<String, dynamic> json) {
    return OnboardingStep(key: json['key'], completed: json['completed']);
  }
}
