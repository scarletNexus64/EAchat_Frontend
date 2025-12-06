import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:eachat/app/utils/string_utils.dart';

class NotificationService extends GetxService {
  static NotificationService get to => Get.find();
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  @override
  void onInit() {
    super.onInit();
    init();
  }

  Future<void> init() async {
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      );

      await _flutterLocalNotificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse:
            (NotificationResponse notificationResponse) {
          if (kDebugMode) {
            print('Notification clicked: ${notificationResponse.payload}');
          }
        },
      );

      await _createNotificationChannel();

      if (kDebugMode) {
        print('Notification service initialized successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing notification service: $e');
      }
    }
  }

  Future<void> _createNotificationChannel() async {
    const androidChannel = AndroidNotificationChannel(
      'otp_channel',
      'OTP Notifications',
      description: 'Canal pour les notifications OTP',
      importance: Importance.max,
      enableVibration: true,
      playSound: true,
    );

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);
  }

  Future<bool> areNotificationsEnabled() async {
    final status = await Permission.notification.status;
    return status.isGranted;
  }

  Future<void> showOtpNotification(String otpCode) async {
    try {
      if (kDebugMode) {
        print('Attempting to show notification for OTP: $otpCode');
      }

      if (!await areNotificationsEnabled()) {
        if (kDebugMode) {
          print('Notifications not enabled');
        }
        return;
      }

      final decodedOtpMessage = StringUtils.decodeString(
          'Votre code de vérification est : $otpCode\nNgoma vous remercie de votre confiance !');

      const androidDetails = AndroidNotificationDetails(
        'otp_channel',
        'OTP Notifications',
        channelDescription: 'Canal pour les notifications OTP',
        importance: Importance.max,
        priority: Priority.high,
        enableVibration: true,
        playSound: true,
        styleInformation: BigTextStyleInformation(''),
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _flutterLocalNotificationsPlugin.show(
        0,
        'Code de vérification Ngoma',
        decodedOtpMessage,
        details,
      );

      if (kDebugMode) {
        print('Notification shown successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error showing notification: $e');
      }
      rethrow;
    }
  }
}
