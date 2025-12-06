import 'package:get/get.dart';
import 'package:intl/intl.dart';

class PaymentModel {
  final int id;
  final int userId;
  final String userName;
  final int packageId;
  final String packageName;
  final String mobileNumber;
  final double amount;
  late final String status;
  final String reference;
  final String description;
  final String externalId;
  final double longitude;
  final double latitude;
  final String city;
  final DateTime createdAt;
  final DateTime updatedAt;

  PaymentModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.packageId,
    required this.packageName,
    required this.mobileNumber,
    required this.amount,
    required this.status,
    required this.reference,
    required this.description,
    required this.externalId,
    required this.longitude,
    required this.latitude,
    required this.city,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: json['id'],
      userId: json['user']['id'],
      userName: '${json['user']['firstname']} ${json['user']['lastname']}',
      packageId: json['package']['package_id'],
      packageName: json['package']['name'],
      mobileNumber: json['mobile_number'],
      amount: double.parse(json['amount'].toString()),
      status: json['status'],
      reference: json['reference'] ?? '',
      description: json['description'],
      externalId: json['external_id'],
      longitude: json['longitude'] ?? 0.0,
      latitude: json['latitude'] ?? 0.0,
      city: json['city'] ?? '',
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  String get statusTranslated {
    switch (status) {
      case 'pending':
        return 'En attente'.tr;
      case 'success':
        return 'Réussi'.tr;
      case 'error':
        return 'Échoué'.tr;
      case 'cancelled':
        return 'Annulé'.tr;
      default:
        return status.tr;
    }
  }

  String get statusColor {
    switch (status) {
      case 'pending':
        return '#FFA500';
      case 'success':
        return '#4CAF50';
      case 'error':
        return '#F44336';
      case 'cancelled':
        return '#9E9E9E';
      default:
        return '#000000';
    }
  }

  String get formattedDate {
    return DateFormat('dd/MM/yyyy HH:mm').format(createdAt);
  }

  String get formattedAmount {
    return NumberFormat.currency(
      symbol: 'XAF',
      decimalDigits: 0,
    ).format(amount);
  }
}

class PaymentResponse {
  final int count;
  final String? next;
  final String? previous;
  final List<PaymentModel> results;

  PaymentResponse({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  factory PaymentResponse.fromJson(Map<String, dynamic> json) {
    return PaymentResponse(
      count: json['count'],
      next: json['next'],
      previous: json['previous'],
      results: (json['results'] as List)
          .map((payment) => PaymentModel.fromJson(payment))
          .toList(),
    );
  }
}