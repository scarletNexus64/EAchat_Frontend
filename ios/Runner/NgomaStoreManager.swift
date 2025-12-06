import StoreKit
import Foundation
import os

/// Gestionnaire principal du store utilisant StoreKit 2
/// Gère les produits, achats et transactions avec des logs détaillés
@available(iOS 15.0, *)
class NgomaStoreManager: ObservableObject {
    
    // MARK: - Properties
    private let plugin: NgomaIapPlugin
    private let logger = OSLog(subsystem: "com.ngoma.iap", category: "StoreManager")
    
    // Produits disponibles
    @Published private(set) var products: [Product] = []
    
    // IDs des produits à charger depuis Configuration.storekit
    private let productIds: Set<String> = [
        "CERTIFICATION_ECO",
        "CERTIFICATION_CLASSIC", 
        "CERTIFICATION_VIP",
        "PREMIUM",
        "STORAGE_L",
        "STORAGE_M",
        "STORAGE_S"
    ]
    
    // Transactions en cours
    private var pendingTransactions: [String: Product] = [:]
    
    // Task pour écouter les mises à jour de transactions
    private var transactionListener: Task<Void, Error>?
    
    // MARK: - Initialization
    init(plugin: NgomaIapPlugin) {
        self.plugin = plugin
        os_log("🛒 [NgomaStoreManager] Initialisation du gestionnaire", log: logger, type: .info)
    }
    
    deinit {
        transactionListener?.cancel()
        os_log("🛒 [NgomaStoreManager] Gestionnaire détruit", log: logger, type: .info)
    }
    
    // MARK: - Store Initialization
    func initialize() async throws {
        os_log("🛒 [NgomaStoreManager] Démarrage de l'initialisation...", log: logger, type: .info)
        
        // Démarrer l'écoute des mises à jour de transactions
        startTransactionListener()
        
        // Charger les produits
        try await loadProducts()
        
        // Traiter les transactions en attente
        await handlePendingTransactions()
        
        os_log("✅ [NgomaStoreManager] Initialisation terminée avec succès", log: logger, type: .info)
    }
    
    // MARK: - Product Loading
    @discardableResult
    func loadProducts() async throws -> [Product] {
        os_log("🛒 [NgomaStoreManager] Chargement des produits: %@", log: logger, type: .info, productIds.description)
        
        do {
            let loadedProducts = try await Product.products(for: productIds)
            
            await MainActor.run {
                self.products = loadedProducts
            }
            
            os_log("✅ [NgomaStoreManager] %d produits chargés avec succès", log: logger, type: .info, loadedProducts.count)
            
            // Log des détails de chaque produit
            for product in loadedProducts {
                os_log("📦 [NgomaStoreManager] Produit: %@ - %@ - %@", log: logger, type: .info, 
                       product.id, product.displayName, product.displayPrice)
            }
            
            return loadedProducts
        } catch {
            os_log("❌ [NgomaStoreManager] Erreur lors du chargement des produits: %@", log: logger, type: .error, error.localizedDescription)
            throw error
        }
    }
    
    // MARK: - Purchase
    func purchaseProduct(productId: String, metadata: [String: Any]? = nil) async throws -> Bool {
        os_log("🛒 [NgomaStoreManager] Tentative d'achat: %@", log: logger, type: .info, productId)
        
        guard let product = products.first(where: { $0.id == productId }) else {
            os_log("❌ [NgomaStoreManager] Produit non trouvé: %@", log: logger, type: .error, productId)
            throw StoreError.productNotFound
        }
        
        os_log("🛒 [NgomaStoreManager] Produit trouvé: %@ - %@", log: logger, type: .info, product.displayName, product.displayPrice)
        
        // Stocker les métadonnées pour cette transaction
        pendingTransactions[productId] = product
        
        do {
            let result = try await product.purchase()
            
            switch result {
            case .success(let verification):
                os_log("✅ [NgomaStoreManager] Achat réussi pour: %@", log: logger, type: .info, productId)
                
                let transaction = try checkVerified(verification)
                
                // Notifier Flutter
                plugin.handlePurchaseUpdate(
                    productId: transaction.productID,
                    transactionId: "\(transaction.id)",
                    state: "purchased",
                    metadata: metadata
                )
                
                // Note: Nous ne finalisons pas la transaction ici
                // Flutter le fera après validation backend
                
                return true
                
            case .userCancelled:
                os_log("⚠️ [NgomaStoreManager] Achat annulé par l'utilisateur: %@", log: logger, type: .default, productId)
                
                plugin.handlePurchaseError(productId: productId, error: StoreError.userCancelled)
                return false
                
            case .pending:
                os_log("⏳ [NgomaStoreManager] Achat en attente: %@", log: logger, type: .default, productId)
                
                plugin.handlePurchaseUpdate(
                    productId: productId,
                    transactionId: "",
                    state: "pending",
                    metadata: metadata
                )
                return true
                
            @unknown default:
                os_log("❌ [NgomaStoreManager] Résultat d'achat inconnu: %@", log: logger, type: .error, productId)
                throw StoreError.unknown
            }
            
        } catch {
            os_log("❌ [NgomaStoreManager] Erreur d'achat pour %@: %@", log: logger, type: .error, productId, error.localizedDescription)
            
            plugin.handlePurchaseError(productId: productId, error: error)
            throw error
        }
    }
    
    // MARK: - Restore Purchases
    func restorePurchases() async throws -> Int {
        os_log("🛒 [NgomaStoreManager] Démarrage de la restauration...", log: logger, type: .info)
        
        var restoredCount = 0
        
        do {
            try await AppStore.sync()
            
            for await result in Transaction.currentEntitlements {
                let transaction = try checkVerified(result)
                
                os_log("🔄 [NgomaStoreManager] Transaction restaurée: %@ - %@", log: logger, type: .info, 
                       transaction.productID, "\(transaction.id)")
                
                // Notifier Flutter
                plugin.handlePurchaseUpdate(
                    productId: transaction.productID,
                    transactionId: "\(transaction.id)",
                    state: "restored"
                )
                
                restoredCount += 1
            }
            
            os_log("✅ [NgomaStoreManager] %d achats restaurés", log: logger, type: .info, restoredCount)
            return restoredCount
            
        } catch {
            os_log("❌ [NgomaStoreManager] Erreur de restauration: %@", log: logger, type: .error, error.localizedDescription)
            throw error
        }
    }
    
    // MARK: - Receipt Validation
    func validateReceipt(transactionId: String) async throws -> [String: Any] {
        os_log("🛒 [NgomaStoreManager] Validation du reçu: %@", log: logger, type: .info, transactionId)
        
        guard let transactionIdUInt = UInt64(transactionId) else {
            os_log("❌ [NgomaStoreManager] ID de transaction invalide: %@", log: logger, type: .error, transactionId)
            throw StoreError.invalidTransactionId
        }
        
        do {
            // Rechercher la transaction
            for await result in Transaction.all {
                let transaction = try checkVerified(result)
                
                if transaction.id == transactionIdUInt {
                    os_log("✅ [NgomaStoreManager] Transaction trouvée pour validation: %@", log: logger, type: .info, transactionId)
                    
                    var validationResult: [String: Any] = [
                        "valid": true,
                        "transactionId": "\(transaction.id)",
                        "originalTransactionId": "\(transaction.originalID)",
                        "productId": transaction.productID,
                        "purchaseDate": ISO8601DateFormatter().string(from: transaction.purchaseDate),
                        "quantity": transaction.purchasedQuantity
                    ]
                    
                    if #available(iOS 16.0, *) {
                        validationResult["environment"] = transaction.environment.rawValue
                    } else {
                        validationResult["environment"] = "unknown"
                    }
                    
                    os_log("✅ [NgomaStoreManager] Validation réussie: %@", log: logger, type: .info, transactionId)
                    return validationResult
                }
            }
            
            os_log("❌ [NgomaStoreManager] Transaction non trouvée: %@", log: logger, type: .error, transactionId)
            throw StoreError.transactionNotFound
            
        } catch {
            os_log("❌ [NgomaStoreManager] Erreur de validation: %@", log: logger, type: .error, error.localizedDescription)
            throw error
        }
    }
    
    // MARK: - Finish Transaction
    func finishTransaction(transactionId: String) async throws -> Bool {
        os_log("🛒 [NgomaStoreManager] Finalisation de la transaction: %@", log: logger, type: .info, transactionId)
        
        guard let transactionIdUInt = UInt64(transactionId) else {
            os_log("❌ [NgomaStoreManager] ID de transaction invalide: %@", log: logger, type: .error, transactionId)
            throw StoreError.invalidTransactionId
        }
        
        do {
            // Rechercher et finaliser la transaction
            for await result in Transaction.all {
                let transaction = try checkVerified(result)
                
                if transaction.id == transactionIdUInt {
                    await transaction.finish()
                    
                    os_log("✅ [NgomaStoreManager] Transaction finalisée: %@", log: logger, type: .info, transactionId)
                    return true
                }
            }
            
            os_log("❌ [NgomaStoreManager] Transaction à finaliser non trouvée: %@", log: logger, type: .error, transactionId)
            return false
            
        } catch {
            os_log("❌ [NgomaStoreManager] Erreur de finalisation: %@", log: logger, type: .error, error.localizedDescription)
            throw error
        }
    }
    
    // MARK: - Transaction Listener
    private func startTransactionListener() {
        os_log("🛒 [NgomaStoreManager] Démarrage de l'écoute des transactions...", log: logger, type: .info)
        
        transactionListener = Task.detached {
            for await result in Transaction.updates {
                do {
                    let transaction = try self.checkVerified(result)
                    
                    await MainActor.run {
                        os_log("🔄 [NgomaStoreManager] Mise à jour de transaction: %@ - %@", 
                               log: self.logger, type: .info, transaction.productID, "\(transaction.id)")
                        
                        self.plugin.handlePurchaseUpdate(
                            productId: transaction.productID,
                            transactionId: "\(transaction.id)",
                            state: "updated"
                        )
                    }
                } catch {
                    await MainActor.run {
                        os_log("❌ [NgomaStoreManager] Erreur de mise à jour de transaction: %@", 
                               log: self.logger, type: .error, error.localizedDescription)
                    }
                }
            }
        }
    }
    
    // MARK: - Pending Transactions
    private func handlePendingTransactions() async {
        os_log("🛒 [NgomaStoreManager] Traitement des transactions en attente...", log: logger, type: .info)
        
        var pendingCount = 0
        
        for await result in Transaction.unfinished {
            do {
                let transaction = try checkVerified(result)
                
                os_log("⏳ [NgomaStoreManager] Transaction en attente: %@ - %@", log: logger, type: .info, 
                       transaction.productID, "\(transaction.id)")
                
                // Notifier Flutter de la transaction en attente
                plugin.handlePurchaseUpdate(
                    productId: transaction.productID,
                    transactionId: "\(transaction.id)",
                    state: "pending"
                )
                
                pendingCount += 1
                
            } catch {
                os_log("❌ [NgomaStoreManager] Erreur lors du traitement d'une transaction en attente: %@", 
                       log: logger, type: .error, error.localizedDescription)
            }
        }
        
        os_log("✅ [NgomaStoreManager] %d transactions en attente traitées", log: logger, type: .info, pendingCount)
    }
    
    // MARK: - Verification Helper
    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error):
            os_log("❌ [NgomaStoreManager] Vérification échouée: %@", log: logger, type: .error, error.localizedDescription)
            throw error
        case .verified(let safe):
            return safe
        }
    }
}

// MARK: - Store Errors
enum StoreError: Error, LocalizedError {
    case productNotFound
    case userCancelled
    case unknown
    case invalidTransactionId
    case transactionNotFound
    
    var errorDescription: String? {
        switch self {
        case .productNotFound:
            return "Produit non trouvé dans le store"
        case .userCancelled:
            return "Achat annulé par l'utilisateur"
        case .unknown:
            return "Erreur inconnue lors de l'achat"
        case .invalidTransactionId:
            return "ID de transaction invalide"
        case .transactionNotFound:
            return "Transaction non trouvée"
        }
    }
}