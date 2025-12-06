
class LocationData {
  final String name;
  final String address;
  final String details;
  final double latitude;
  final double longitude;

  LocationData({
    this.name = '',
    this.address = '',
    this.details = '',
    this.latitude = 0.0,
    this.longitude = 0.0,
  });

  bool get isEmpty => name.isEmpty && address.isEmpty && details.isEmpty;

  Map<String, dynamic> toJson() => {
        'name': name,
        'address': address,
        'details': details,
        'latitude': latitude,
        'longitude': longitude,
      };
}
