import UIKit
import Flutter
import GoogleMaps
import GoogleSignIn
import FirebaseCore
import FirebaseMessaging

@main
@objc class AppDelegate: FlutterAppDelegate {
    
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    
    // 1. Initialiser Firebase EN PREMIER
    print("🔥 Initialisation de Firebase...")
    if FirebaseApp.app() == nil {
        FirebaseApp.configure()
        print("✅ Firebase configuré avec succès")
    } else {
        print("✅ Firebase déjà configuré")
    }
    
    // 2. Configuration Google Maps
    print("🔑 Initialisation de Google Maps...")
    GMSServices.provideAPIKey("AIzaSyAffUHSFli6kMnjkfJOKBGO6AN828ixJPo")
    print("✅ Google Maps initialisé avec succès")
    
    // 3. Configuration Google Sign-In
    print("🔑 Configuration de Google Sign-In...")
    
    // Vérifier si Firebase a bien un client ID
    guard let clientID = FirebaseApp.app()?.options.clientID else {
      print("❌ Erreur critique: Impossible de récupérer le CLIENT_ID depuis Firebase")
      print("❌ Vérifiez que GoogleService-Info.plist est bien ajouté au projet")
      fatalError("No client ID found in Firebase configuration")
    }
    
    print("📝 Client ID trouvé: \(clientID)")
    
    // Configurer Google Sign-In
    GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
    
    // IMPORTANT: Restaurer l'état de connexion précédent
    GIDSignIn.sharedInstance.restorePreviousSignIn { user, error in
        if let error = error {
            print("⚠️ Impossible de restaurer la session: \(error.localizedDescription)")
        } else if let user = user {
            print("✅ Session Google restaurée pour: \(user.profile?.email ?? "unknown")")
        }
    }
    
    print("✅ Google Sign-In configuré avec succès")
    
    // 4. Configuration des notifications
    UNUserNotificationCenter.current().delegate = self
    
    let authOptions: UNAuthorizationOptions = [.alert, .badge, .sound]
    UNUserNotificationCenter.current().requestAuthorization(
      options: authOptions,
      completionHandler: { granted, error in
        print("📱 Notifications autorisées: \(granted)")
        if let error = error {
            print("❌ Erreur autorisation notifications: \(error)")
        }
      }
    )
    
    application.registerForRemoteNotifications()
    
    // 5. Configuration du delegate Firebase Messaging
    Messaging.messaging().delegate = self
    
    // 6. Enregistrement des plugins Flutter
    GeneratedPluginRegistrant.register(with: self)
    
    // 7. Enregistrement du plugin IAP personnalisé
    if #available(iOS 15.0, *) {
        print("🛒 Enregistrement du plugin IAP...")
        let controller = window?.rootViewController as! FlutterViewController
        NgomaIapPlugin.register(with: registrar(forPlugin: "NgomaIapPlugin")!)
        print("✅ Plugin IAP enregistré avec succès")
    } else {
        print("⚠️ Plugin IAP non disponible sur iOS < 15.0")
    }
    
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
  
  // IMPORTANT: Gestion des URLs pour Google Sign-In
  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey : Any] = [:]
  ) -> Bool {
    print("📱 URL reçue: \(url.absoluteString)")
    
    // Vérifier le scheme
    if url.scheme?.hasPrefix("com.googleusercontent.apps") == true {
        print("✅ URL Google Sign-In détectée")
        let handled = GIDSignIn.sharedInstance.handle(url)
        print("✅ URL traitée par Google Sign-In: \(handled)")
        return handled
    }
    
    // Pour les autres URLs, laisser Flutter gérer
    print("🔄 URL transmise à Flutter")
    return super.application(app, open: url, options: options)
  }
  
  // Support iOS 9
  override func application(
    _ application: UIApplication,
    open url: URL,
    sourceApplication: String?,
    annotation: Any
  ) -> Bool {
    print("📱 URL reçue (iOS 9): \(url.absoluteString)")
    return GIDSignIn.sharedInstance.handle(url)
  }
  
  // APNS Token
  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    print("📲 Token APNS reçu")
    // Donner le token à Firebase
    Messaging.messaging().apnsToken = deviceToken
    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
  }
  
  override func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    print("❌ Échec de l'enregistrement APNS: \(error.localizedDescription)")
  }
  
  // Méthodes de UNUserNotificationCenterDelegate (sans override car déjà dans FlutterAppDelegate)
    override
  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    print("📬 Notification reçue au premier plan")
    
    if #available(iOS 14.0, *) {
        completionHandler([[.banner, .badge, .sound]])
    } else {
        completionHandler([[.alert, .badge, .sound]])
    }
  }
  
    override
  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    print("👆 Interaction avec notification: \(response.actionIdentifier)")
    completionHandler()
  }
}

// MARK: - Firebase Messaging Delegate
extension AppDelegate: MessagingDelegate {
  func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
    print("📱 FCM Token reçu: \(fcmToken ?? "nil")")
    
    // Envoyer le token au channel Flutter si nécessaire
    if let token = fcmToken {
        let dataDict: [String: String] = ["token": token]
        NotificationCenter.default.post(
            name: Notification.Name("FCMToken"),
            object: nil,
            userInfo: dataDict
        )
    }
  }
}
