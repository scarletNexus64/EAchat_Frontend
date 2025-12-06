import Flutter
import StoreKit
import Foundation
import os

/// Plugin natif iOS pour gérer les achats In-App avec StoreKit 2
/// Communique avec le service Flutter via des MethodChannels
@available(iOS 15.0, *)
public class NgomaIapPlugin: NSObject, FlutterPlugin {
    
    // MARK: - Properties
    private var channel: FlutterMethodChannel?
    private var storeManager: NgomaStoreManager?
    private let logger = OSLog(subsystem: "com.ngoma.iap", category: "Plugin")
    
    // MARK: - Flutter Plugin Registration
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "ngoma_iap", binaryMessenger: registrar.messenger())
        let instance = NgomaIapPlugin()
        instance.channel = channel
        registrar.addMethodCallDelegate(instance, channel: channel)
        
        os_log("🛒 [NgomaIapPlugin] Plugin registré avec succès", log: instance.logger, type: .info)
    }
    
    // MARK: - Method Channel Handler
    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        os_log("🛒 [NgomaIapPlugin] Appel de méthode reçu: %@", log: logger, type: .info, call.method)
        
        switch call.method {
        case "initializeStore":
            initializeStore(result: result)
        case "loadProducts":
            loadProducts(result: result)
        case "purchaseProduct":
            purchaseProduct(call: call, result: result)
        case "restorePurchases":
            restorePurchases(result: result)
        case "validateReceipt":
            validateReceipt(call: call, result: result)
        case "finishTransaction":
            finishTransaction(call: call, result: result)
        case "getStoreInfo":
            getStoreInfo(result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    // MARK: - Store Initialization
    private func initializeStore(result: @escaping FlutterResult) {
        os_log("🛒 [NgomaIapPlugin] Initialisation du store...", log: logger, type: .info)
        
        guard #available(iOS 15.0, *) else {
            os_log("❌ [NgomaIapPlugin] iOS 15.0+ requis pour StoreKit 2", log: logger, type: .error)
            result(FlutterError(code: "IOS_VERSION", message: "iOS 15.0 ou plus récent requis", details: nil))
            return
        }
        
        do {
            storeManager = NgomaStoreManager(plugin: self)
            
            Task {
                do {
                    try await storeManager?.initialize()
                    os_log("✅ [NgomaIapPlugin] Store initialisé avec succès", log: self.logger, type: .info)
                    
                    DispatchQueue.main.async {
                        result(true)
                    }
                } catch {
                    os_log("❌ [NgomaIapPlugin] Erreur d'initialisation: %@", log: self.logger, type: .error, error.localizedDescription)
                    
                    DispatchQueue.main.async {
                        result(FlutterError(code: "INIT_ERROR", message: error.localizedDescription, details: nil))
                    }
                }
            }
        } catch {
            os_log("❌ [NgomaIapPlugin] Erreur lors de la création du StoreManager: %@", log: logger, type: .error, error.localizedDescription)
            result(FlutterError(code: "INIT_ERROR", message: error.localizedDescription, details: nil))
        }
    }
    
    // MARK: - Product Loading
    private func loadProducts(result: @escaping FlutterResult) {
        os_log("🛒 [NgomaIapPlugin] Chargement des produits...", log: logger, type: .info)
        
        guard let storeManager = storeManager else {
            os_log("❌ [NgomaIapPlugin] Store non initialisé", log: logger, type: .error)
            result(FlutterError(code: "STORE_NOT_INITIALIZED", message: "Store non initialisé", details: nil))
            return
        }
        
        Task {
            do {
                let products = try await storeManager.loadProducts()
                let productsData = products.map { product in
                    return [
                        "productID": product.id,
                        "displayName": product.displayName,
                        "description": product.description,
                        "price": NSDecimalNumber(decimal: product.price).doubleValue,
                        "priceLocale": product.priceFormatStyle.locale.identifier,
                        "priceFormatted": product.displayPrice,
                        "type": product.type.rawValue
                    ]
                }
                
                os_log("✅ [NgomaIapPlugin] %d produits chargés", log: self.logger, type: .info, products.count)
                
                DispatchQueue.main.async {
                    result(productsData)
                    self.sendToFlutter(method: "onProductsLoaded", data: productsData)
                }
            } catch {
                os_log("❌ [NgomaIapPlugin] Erreur de chargement des produits: %@", log: self.logger, type: .error, error.localizedDescription)
                
                DispatchQueue.main.async {
                    result(FlutterError(code: "LOAD_PRODUCTS_ERROR", message: error.localizedDescription, details: nil))
                }
            }
        }
    }
    
    // MARK: - Purchase
    private func purchaseProduct(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let productId = args["productId"] as? String else {
            os_log("❌ [NgomaIapPlugin] Arguments d'achat invalides", log: logger, type: .error)
            result(FlutterError(code: "INVALID_ARGS", message: "Arguments d'achat invalides", details: nil))
            return
        }
        
        let metadata = args["metadata"] as? [String: Any]
        
        os_log("🛒 [NgomaIapPlugin] Démarrage de l'achat pour: %@", log: logger, type: .info, productId)
        if let metadata = metadata {
            os_log("🛒 [NgomaIapPlugin] Métadonnées: %@", log: logger, type: .info, String(describing: metadata))
        }
        
        guard let storeManager = storeManager else {
            os_log("❌ [NgomaIapPlugin] Store non initialisé", log: logger, type: .error)
            result(FlutterError(code: "STORE_NOT_INITIALIZED", message: "Store non initialisé", details: nil))
            return
        }
        
        Task {
            do {
                let success = try await storeManager.purchaseProduct(productId: productId, metadata: metadata)
                
                os_log("🛒 [NgomaIapPlugin] Résultat de l'achat: %d", log: self.logger, type: .info, success)
                
                DispatchQueue.main.async {
                    result(success)
                }
            } catch {
                os_log("❌ [NgomaIapPlugin] Erreur d'achat: %@", log: self.logger, type: .error, error.localizedDescription)
                
                DispatchQueue.main.async {
                    result(FlutterError(code: "PURCHASE_ERROR", message: error.localizedDescription, details: nil))
                }
            }
        }
    }
    
    // MARK: - Restore Purchases
    private func restorePurchases(result: @escaping FlutterResult) {
        os_log("🛒 [NgomaIapPlugin] Restauration des achats...", log: logger, type: .info)
        guard let storeManager = storeManager else {
            os_log("❌ [NgomaIapPlugin] Store non initialisé", log: logger, type: .error)
            result(FlutterError(code: "STORE_NOT_INITIALIZED", message: "Store non initialisé", details: nil))
            return
        }
        Task {
            do {
                let restoredCount = try await storeManager.restorePurchases()
                os_log("✅ [NgomaIapPlugin] %d achats restaurés", log: self.logger, type: .info, restoredCount)
                DispatchQueue.main.async {
                    result(true)
                    self.sendToFlutter(method: "onRestoreCompleted", data: [
                        "restoredCount": restoredCount
                    ])
                }
            } catch {
                os_log("❌ [NgomaIapPlugin] Erreur de restauration: %@", log: self.logger, type: .error, error.localizedDescription)
                DispatchQueue.main.async {
                    result(FlutterError(code: "RESTORE_ERROR", message: error.localizedDescription, details: nil))
                }
            }
        }
    }
    // MARK: - Receipt Validation
    private func validateReceipt(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let transactionId = args["transactionId"] as? String else {
            os_log("❌ [NgomaIapPlugin] Arguments de validation invalides", log: logger, type: .error)
            result(FlutterError(code: "INVALID_ARGS", message: "Arguments de validation invalides", details: nil))
            return
        }
        os_log("🛒 [NgomaIapPlugin] Validation du reçu pour: %@", log: logger, type: .info, transactionId)
        guard let storeManager = storeManager else {
            os_log("❌ [NgomaIapPlugin] Store non initialisé", log: logger, type: .error)
            result(FlutterError(code: "STORE_NOT_INITIALIZED", message: "Store non initialisé", details: nil))
            return
        }
        Task {
            do {
                let validationResult = try await storeManager.validateReceipt(transactionId: transactionId)
                os_log("✅ [NgomaIapPlugin] Validation terminée pour: %@", log: self.logger, type: .info, transactionId)
                DispatchQueue.main.async {
                    result(validationResult)
                }
            } catch {
                os_log("❌ [NgomaIapPlugin] Erreur de validation: %@", log: self.logger, type: .error, error.localizedDescription)
                DispatchQueue.main.async {
                    result(FlutterError(code: "VALIDATION_ERROR", message: error.localizedDescription, details: nil))
                }
            }
        }
    }

    // MARK: - Finish Transaction
    private func finishTransaction(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let transactionId = args["transactionId"] as? String else {
            os_log("❌ [NgomaIapPlugin] Arguments de finalisation invalides", log: logger, type: .error)
            result(FlutterError(code: "INVALID_ARGS", message: "Arguments de finalisation invalides", details: nil))
            return
        }
        os_log("🛒 [NgomaIapPlugin] Finalisation de la transaction: %@", log: logger, type: .info, transactionId)
        guard let storeManager = storeManager else {
            os_log("❌ [NgomaIapPlugin] Store non initialisé", log: logger, type: .error)
            result(FlutterError(code: "STORE_NOT_INITIALIZED", message: "Store non initialisé", details: nil))
            return
        }
        Task {
            do {
                let success = try await storeManager.finishTransaction(transactionId: transactionId)
                
                os_log("✅ [NgomaIapPlugin] Transaction finalisée: %@", log: self.logger, type: .info, transactionId)
                
                DispatchQueue.main.async {
                    result(success)
                }
            } catch {
                os_log("❌ [NgomaIapPlugin] Erreur de finalisation: %@", log: self.logger, type: .error, error.localizedDescription)
                
                DispatchQueue.main.async {
                    result(FlutterError(code: "FINISH_ERROR", message: error.localizedDescription, details: nil))
                }
            }
        }
    }
    
    // MARK: - Store Info
    private func getStoreInfo(result: @escaping FlutterResult) {
        os_log("🛒 [NgomaIapPlugin] Récupération des infos du store...", log: logger, type: .info)
        
        let storeInfo: [String: Any] = [
            "canMakePayments": SKPaymentQueue.canMakePayments(),
            "storefront": SKPaymentQueue.default().storefront?.countryCode ?? "unknown",
            "storeKitVersion": "2.0",
            "iosVersion": UIDevice.current.systemVersion
        ]
        
        os_log("✅ [NgomaIapPlugin] Infos du store récupérées", log: logger, type: .info)
        result(storeInfo)
    }
    
    // MARK: - Communication with Flutter
    func sendToFlutter(method: String, data: Any?) {
        guard let channel = channel else {
            os_log("❌ [NgomaIapPlugin] Channel Flutter non disponible", log: logger, type: .error)
            return
        }
        
        os_log("📡 [NgomaIapPlugin] Envoi vers Flutter: %@", log: logger, type: .info, method)
        
        DispatchQueue.main.async {
            channel.invokeMethod(method, arguments: data)
        }
    }
    
    // MARK: - Purchase Update Handling
    func handlePurchaseUpdate(productId: String, transactionId: String, state: String, metadata: [String: Any]? = nil) {
        os_log("🛒 [NgomaIapPlugin] Mise à jour d'achat: %@ - %@", log: logger, type: .info, productId, state)
        
        var updateData: [String: Any] = [
            "productID": productId,
            "transactionID": transactionId,
            "state": state
        ]
        
        if let metadata = metadata {
            updateData["metadata"] = metadata
        }
        
        sendToFlutter(method: "onPurchaseUpdate", data: updateData)
    }
    
    // MARK: - Error Handling
    func handlePurchaseError(productId: String?, error: Error) {
        os_log("❌ [NgomaIapPlugin] Erreur d'achat: %@", log: logger, type: .error, error.localizedDescription)
        
        let errorData: [String: Any] = [
            "productID": productId ?? "",
            "code": (error as NSError).code,
            "message": error.localizedDescription,
            "domain": (error as NSError).domain
        ]
        
        sendToFlutter(method: "onPurchaseError", data: errorData)
    }
}