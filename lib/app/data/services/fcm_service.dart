import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/modules/notification/controllers/notification_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/firebase_options.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);

    await setupFlutterNotifications();

    showFlutterNotification(message);

    if (kDebugMode) {
      print('Handling a background message: ${message.messageId}');
      print('Message data: ${message.data}');
    }
  } catch (e) {
    if (kDebugMode) {
      print('Error in background message handler: $e');
    }
  }
}

/// Create a [AndroidNotificationChannel] for heads up notifications
late AndroidNotificationChannel channel;

/// Initialize the [FlutterLocalNotificationsPlugin] package.
late FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin;

bool isFlutterLocalNotificationsInitialized = false;

/// Setup Flutter local notifications
Future<void> setupFlutterNotifications() async {
  if (isFlutterLocalNotificationsInitialized) {
    return;
  }

  try {
    // Create Android notification channel
    channel = const AndroidNotificationChannel(
      'ngoma_messages', // id
      'Message Notifications', // title
      description: 'This channel is used for message notifications.',
      importance: Importance.high,
      enableVibration: true,
      showBadge: true,
    );

    flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    if (Firebase.apps.isNotEmpty) {
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    isFlutterLocalNotificationsInitialized = true;
  } catch (e) {
    if (kDebugMode) {
      print('Error setting up notifications: $e');
    }
  }
}

void showFlutterNotification(RemoteMessage message) {
  try {
    RemoteNotification? notification = message.notification;
    // ignore: unused_local_variable
    AndroidNotification? android = message.notification?.android;

    String messageType = message.data['message_type'] ?? 'text';
    String notificationBody = notification?.body ?? 'New message';

    if (messageType == 'audio' &&
        (notification?.body == null || notification!.body!.isEmpty)) {
      notificationBody = '🎵 Audio Message';
    } else if (messageType == 'image' &&
        (notification?.body == null || notification!.body!.isEmpty)) {
      notificationBody = '📷 Image';
    } else if (messageType == 'video' &&
        (notification?.body == null || notification!.body!.isEmpty)) {
      notificationBody = '🎬 Video';
    }

    if (!kIsWeb) {
      flutterLocalNotificationsPlugin.show(
        notification.hashCode,
        notification?.title ?? message.data['sender_name'] ?? 'New message',
        notificationBody,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            icon: '@mipmap/ic_launcher',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode(message.data),
      );

      if (kDebugMode) {
        print(
            '📱 Notification shown: ${notification?.title} - $notificationBody');
      }
    }
  } catch (e) {
    if (kDebugMode) {
      print('Error showing notification: $e');
    }
  }
}

class FCMService extends GetxService {
  late final FirebaseMessaging _firebaseMessaging;

  late final TempStorageService _tempStorage;
  final _fcmToken = Rxn<String>();
  final _isInitialized = false.obs;

  String? get fcmToken => _fcmToken.value;
  bool get isInitialized => _isInitialized.value;

  Future<FCMService> init() async {
    try {
      if (_isInitialized.value) {
        if (kDebugMode) {
          print('FCM Service already initialized');
        }
        return this;
      }
      _tempStorage = Get.find<TempStorageService>();
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        if (kDebugMode) {
          print('Firebase initialized successfully');
        }
      }

      _firebaseMessaging = FirebaseMessaging.instance;

      FirebaseMessaging.onBackgroundMessage(
          _firebaseMessagingBackgroundHandler);

      await setupFlutterNotifications();

      NotificationSettings settings =
          await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      if (kDebugMode) {
        print(
            'User granted notification permission: ${settings.authorizationStatus}');
      }

      _fcmToken.value = await _firebaseMessaging.getToken();
      if (kDebugMode) {
        print('FCM Token: ${_fcmToken.value}');
      }

      if (_tempStorage.isUserLoggedIn()) {
        await _updateFCMTokenOnServer(_fcmToken.value!);
      }

      _firebaseMessaging.onTokenRefresh.listen((newToken) {
        _fcmToken.value = newToken;
        if (_tempStorage.isUserLoggedIn()) {
          _updateFCMTokenOnServer(newToken);
        }
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (kDebugMode) {
          print('Got a message in the foreground!');
          print('Message data: ${message.data}');
          if (message.notification != null) {
            print('Message notification: ${message.notification!.title}');
          }
        }
        _processMessageData(message.data);

        showFlutterNotification(message);
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        if (kDebugMode) {
          print('Message opened app: ${message.data}');
        }
        _handleNotificationTap(message.data);
      });

      final initialMessage = await _firebaseMessaging.getInitialMessage();
      if (initialMessage != null) {
        if (kDebugMode) {
          print('Initial message: ${initialMessage.data}');
        }
        _handleNotificationTap(initialMessage.data);
      }

      flutterLocalNotificationsPlugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          if (response.payload != null) {
            try {
              final data = jsonDecode(response.payload!);
              _handleNotificationTap(data);
            } catch (e) {
              if (kDebugMode) {
                print('Error handling notification tap: $e');
              }
            }
          }
        },
      );

      _isInitialized.value = true;
      if (kDebugMode) {
        print('FCM Service initialized successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing FCM service: $e');
      }
    }

    return this;
  }

  void _processMessageData(Map<String, dynamic> data) {
    try {
      final currentUserId = _tempStorage.getUserId()?.toString();
      final senderId = data['sender_id'];

      if (currentUserId == null || senderId == currentUserId) {
        return;
      }

      final notificationType = data['notification_type'];

      final isSystemOrSpecialNotification = notificationType == 'system' ||
          notificationType == 'wishlist_add' ||
          notificationType == 'comment' ||
          (!data.containsKey('conversation_id') &&
              !data.containsKey('message_type'));

      if (isSystemOrSpecialNotification &&
          Get.isRegistered<NotificationController>()) {
        final notificationController = Get.find<NotificationController>();
        notificationController.incrementUnreadCount();
        notificationController.refreshNotifications();

        if (kDebugMode) {
          print(
              '🔔 Notification ${notificationType ?? "système"} reçue: compteur mis à jour');
          if (notificationType == 'comment') {
            print('💬 Notification de type "commentaire" reçue');
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur dans le traitement de notification: $e');
      }
    }
  }

  Future<bool> _updateFCMTokenOnServer(String token) async {
    try {
      final authToken = _tempStorage.getAuthToken();
      if (authToken == null) {
        if (kDebugMode) {
          print('Cannot update FCM token: Not logged in');
        }
        return false;
      }

      if (kDebugMode) {
        print(
            '🔔 Registering FCM token with server: ${token.substring(0, min(token.length, 15))}...');
        print('🔔 Using URL: ${ApiConstants.updateFcmToken}');
      }

      final deviceInfo = {
        'platform': Platform.operatingSystem,
        'version': Platform.operatingSystemVersion,
        'device_id':
            '${Platform.operatingSystem}-${DateTime.now().millisecondsSinceEpoch}'
      };

      final response = await http.post(
        Uri.parse(ApiConstants
            .updateFcmToken), // Use the constant instead of string concat
        headers: {
          'Authorization': authToken,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'fcm_token': token,
          'device_info': deviceInfo,
        }),
      );

      if (kDebugMode) {
        print('🔔 FCM token registration response: ${response.statusCode}');
        print('🔔 Response body: ${response.body}');
      }

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('✅ FCM token registered successfully with server');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('❌ Failed to register FCM token: ${response.statusCode}');
          print('Response: ${response.body}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error registering FCM token: $e');
      }
      return false;
    }
  }

  void _handleNotificationTap(Map<String, dynamic> data) {
    try {
      if (!_tempStorage.isUserLoggedIn()) {
        Get.offAllNamed(Routes.MAIN);
        return;
      }

      final notificationType = data['notification_type'];

      if (notificationType == 'wishlist_add') {
        Get.toNamed(Routes.NOTIFICATION);

        if (kDebugMode) {
          print('❤️ Redirection vers les notifications (wishlist)');
        }
        return;
      }

      if (notificationType == 'comment') {
        Get.toNamed(Routes.NOTIFICATION);

        if (kDebugMode) {
          print('💬 Redirection vers le profil pour voir les commentaires');
        }
        return;
      }

      if (notificationType == 'system' ||
          (!data.containsKey('conversation_id') &&
              !data.containsKey('message_type'))) {
        Get.toNamed(Routes.NOTIFICATION);

        final notificationId = data['notification_id'];
        if (notificationId != null &&
            Get.isRegistered<NotificationController>()) {
          final notificationController = Get.find<NotificationController>();
          notificationController.refreshNotifications();
        }

        if (kDebugMode) {
          print('🔔 Redirection vers les notifications');
        }
        return;
      }

      final conversationId = data['conversation_id'];
      final senderId = data['sender_id'];
      final senderName = data['sender_name'] ?? 'User';
      final senderProfile = data['sender_profile'];

      if (senderId == null || conversationId == null) {
        Get.offAllNamed(Routes.MAIN);
        return;
      }

      final user = User(
        id: senderId,
        username: senderName,
        firstname: senderName,
        lastname: '',
        mobileNumber: '',
        birthday: DateTime.now(),
        gender: 'unknown',
        accountType: 'personal',
        createdAt: DateTime.now(),
        profile: senderProfile,
      );

      Get.offNamedUntil(
        Routes.MESSAGES,
        (route) => route.settings.name == Routes.MAIN,
        arguments: {
          'conversationId': conversationId,
          'userId': senderId,
          'user': user,
        },
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error navigating to conversation: $e');
      }
      Get.offAllNamed(Routes.MAIN);
    }
  }

  Future<bool> checkTokenRegistration() async {
    try {
      if (!_isInitialized.value) {
        if (kDebugMode) {
          print(
              '🔔 FCM service not initialized during token check, initializing...');
        }
        await init();
      }

      if (_fcmToken.value == null) {
        if (kDebugMode) {
          print('⚠️ No FCM token available to register');
        }

        _fcmToken.value = await _firebaseMessaging.getToken();
        if (_fcmToken.value == null) {
          if (kDebugMode) {
            print('❌ Failed to get FCM token after retry');
          }
          return false;
        }
      }

      if (kDebugMode) {
        print(
            '🔔 FCM token available: ${_fcmToken.value!.substring(0, 15)}...');
      }

      if (!_tempStorage.isUserLoggedIn()) {
        if (kDebugMode) {
          print('⚠️ Cannot check token registration: User not logged in');
        }
        return false;
      }

      final authToken = _tempStorage.getAuthToken();
      if (authToken == null) {
        if (kDebugMode) {
          print('⚠️ Cannot check token registration: No auth token');
        }
        return false;
      }

      try {
        final response = await http.get(
          Uri.parse('${ApiConstants.baseUrl}/user/fcm-tokens/'),
          headers: {
            'Authorization': authToken,
            'Content-Type': 'application/json',
          },
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final tokens = (data['tokens'] as List?)?.cast<String>() ?? [];

          if (tokens.contains(_fcmToken.value)) {
            if (kDebugMode) {
              print('✅ FCM token is registered on server');
            }
            return true;
          } else {
            if (kDebugMode) {
              print('⚠️ FCM token not found on server, registering now...');
            }

            await registerUserToken();
            return true;
          }
        } else {
          if (kDebugMode) {
            print(
                '⚠️ Failed to check FCM token registration: ${response.statusCode}');
          }
          return false;
        }
      } catch (e) {
        if (kDebugMode) {
          print('❌ Error checking FCM token registration: $e');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in checkTokenRegistration: $e');
      }
      return false;
    }
  }

  Future<bool> registerUserToken() async {
    try {
      if (!_isInitialized.value) {
        await init();
      }

      if (_fcmToken.value == null) {
        _fcmToken.value = await _firebaseMessaging.getToken();
        if (_fcmToken.value == null) {
          if (kDebugMode) {
            print('❌ No FCM token available to register');
          }
          return false;
        }
      }

      final authToken = _tempStorage.getAuthToken();
      if (authToken == null) {
        if (kDebugMode) {
          print('❌ Cannot register FCM token: User not authenticated');
        }
        return false;
      }

      if (kDebugMode) {
        print(
            '🔔 Registering FCM token with server: ${_fcmToken.value!.substring(0, 15)}...');
      }

      final deviceInfo = {
        'platform': Platform.operatingSystem,
        'version': Platform.operatingSystemVersion,
        'device_id':
            '${Platform.operatingSystem}-${DateTime.now().millisecondsSinceEpoch}'
      };

      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/user/update-fcm-token/'),
        headers: {
          'Authorization': authToken,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'fcm_token': _fcmToken.value,
          'device_info': deviceInfo,
        }),
      );

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print(
              '✅ ${response.toString()} FCM token registered successfully with server');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('❌ Failed to register FCM token: ${response.statusCode}');
          print('Response: ${response.body}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error registering FCM token: $e');
      }
      return false;
    }
  }

  Future<bool> unregisterUserToken() async {
    try {
      if (!_isInitialized.value) {
        if (kDebugMode) {
          print('FCM Service not initialized, cannot unregister token');
        }
        return false;
      }

      final authToken = _tempStorage.getAuthToken();
      if (authToken == null) {
        if (kDebugMode) {
          print('Cannot unregister FCM token: Not logged in');
        }
        return false;
      }

      if (_fcmToken.value == null) {
        if (kDebugMode) {
          print('Cannot unregister FCM token: No token available');
        }
        return false;
      }

      final response = await http.delete(
        Uri.parse(ApiConstants.removeFcmToken),
        headers: {
          'Authorization': authToken,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'fcm_token': _fcmToken.value,
        }),
      );

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('✅ FCM token removed from server successfully');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('❌ Failed to remove FCM token: ${response.statusCode}');
          print('Response: ${response.body}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error removing FCM token: $e');
      }
      return false;
    }
  }

  Future<List<String>> getFcmTokens() async {
    try {
      final authToken = _tempStorage.getAuthToken();
      if (authToken == null) {
        if (kDebugMode) {
          print('Cannot get FCM tokens: Not logged in');
        }
        return [];
      }

      final response = await http.get(
        Uri.parse(ApiConstants.getFcmTokens),
        headers: {
          'Authorization': authToken,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final tokens = (data['tokens'] as List?)?.cast<String>() ?? [];
        if (kDebugMode) {
          print('✅ Retrieved ${tokens.length} FCM tokens from server');
        }
        return tokens;
      } else {
        if (kDebugMode) {
          print('❌ Failed to get FCM tokens: ${response.statusCode}');
        }
        return [];
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting FCM tokens: $e');
      }
      return [];
    }
  }
}
