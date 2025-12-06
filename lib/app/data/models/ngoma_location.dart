import 'package:eachat/app/utils/string_utils.dart';

class Location {
  final int? id;
  final String name;
  final double latitude;
  final double longitude;
  final int userId;
  final bool isDefault;

  Location({
    this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.userId,
    this.isDefault = false,
  });

  factory Location.fromJson(Map<String, dynamic> json) {
    String locationName = '';
    if (json['name'] != null) {
      if (json['name'] is String) {
        locationName = StringUtils.decodeString(json['name']);
      } else if (json['name'] is Map) {
        final nameMap = json['name'] as Map<String, dynamic>;
        locationName = nameMap['fr'] ??
            nameMap['en'] ??
            nameMap.values.first?.toString() ??
            '';
        locationName = StringUtils.decodeString(locationName);
      }
    }

    return Location(
      id: json['id'],
      name: locationName,
      latitude: json['latitude']?.toDouble() ?? 0.0,
      longitude: json['longitude']?.toDouble() ?? 0.0,
      userId: json['user'] ?? 0,
      isDefault: json['default'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'name': StringUtils.decodeString(name),
        'latitude': latitude,
        'longitude': longitude,
        'user_id': userId,
        'default': isDefault,
      };
}
