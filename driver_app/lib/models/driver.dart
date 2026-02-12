class Driver {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String licenseNumber;
  final bool isActive;
  final DateTime? lastLogin;

  Driver({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.licenseNumber,
    this.isActive = true,
    this.lastLogin,
  });

  factory Driver.fromJson(Map<String, dynamic> json) {
    return Driver(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      phone: json['phone'],
      licenseNumber: json['licenseNumber'],
      isActive: json['isActive'] ?? true,
      lastLogin: json['lastLogin'] != null ? DateTime.parse(json['lastLogin']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'licenseNumber': licenseNumber,
      'isActive': isActive,
      'lastLogin': lastLogin?.toIso8601String(),
    };
  }
}

class Bus {
  final String id;
  final String routeName;
  final String routeNumber;
  final int capacity;
  final String? assignedDriverId;
  final bool isActive;

  Bus({
    required this.id,
    required this.routeName,
    required this.routeNumber,
    required this.capacity,
    this.assignedDriverId,
    this.isActive = true,
  });

  factory Bus.fromJson(Map<String, dynamic> json) {
    return Bus(
      id: json['id'],
      routeName: json['routeName'],
      routeNumber: json['routeNumber'],
      capacity: json['capacity'],
      assignedDriverId: json['assignedDriverId'],
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'routeName': routeName,
      'routeNumber': routeNumber,
      'capacity': capacity,
      'assignedDriverId': assignedDriverId,
      'isActive': isActive,
    };
  }
}
