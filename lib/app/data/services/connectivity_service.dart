import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';
import '../core/utils.dart';

class ConnectivityService extends GetxService {
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  Timer? _connectivityCheckTimer;
  final RxBool isConnected = true.obs;
  final Connectivity _connectivity = Connectivity();

  Future<ConnectivityService> init() async {
    print('🔌 ConnectivityService: Initializing...');
    await _checkInitialConnection();
    _setupConnectivityListener();
    _startPeriodicCheck();
    print('✅ ConnectivityService: Initialized successfully');
    return this;
  }

  Future<void> _checkInitialConnection() async {
    final hasConnection = await ConnectivityUtils.isInternetAvailable();
    isConnected.value = hasConnection;
    print('🔍 ConnectivityService: Initial connection status: $hasConnection');
  }

  void _setupConnectivityListener() {
    print('🎧 ConnectivityService: Setting up connectivity listener...');
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      (List<ConnectivityResult> results) {
        print('📱 ConnectivityService: onConnectivityChanged triggered');
        _handleConnectivityChange(results);
      },
      onError: (error) {
        print('❌ ConnectivityService: Error in connectivity listener: $error');
      },
    );
    print('✅ ConnectivityService: Connectivity listener set up successfully');
  }

  Future<void> _handleConnectivityChange(List<ConnectivityResult> results) async {
    print('📡 ConnectivityService: Connectivity changed - Results: $results');
    
    final wasConnected = isConnected.value;
    
    final hasRealConnection = await ConnectivityUtils.isInternetAvailable();
    isConnected.value = hasRealConnection;
    
    print('🔄 ConnectivityService: Was connected: $wasConnected, Is connected now: $hasRealConnection');

    if (!isConnected.value && wasConnected) {
      print('❌ ConnectivityService: Lost connection - showing offline page');
      _showOfflinePage();
    } else if (isConnected.value && !wasConnected) {
      print('✅ ConnectivityService: Connection restored - restoring previous route');
      _restorePreviousRoute();
    }
  }

  void _showOfflinePage() {
    print('🚀 ConnectivityService: Connection lost - updating state');
  }

  void _restorePreviousRoute() {
    print('✅ ConnectivityService: Connection restored - updating state');
  }

  void _startPeriodicCheck() {
    print('⏰ ConnectivityService: Starting periodic connectivity check');
    _connectivityCheckTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) async {
        final hasRealConnection = await ConnectivityUtils.isInternetAvailable();
        final wasConnected = isConnected.value;
        
        if (wasConnected != hasRealConnection) {
          print('🔄 ConnectivityService: Periodic check - connection changed from $wasConnected to $hasRealConnection');
          isConnected.value = hasRealConnection;
          
          if (!hasRealConnection) {
            print('❌ ConnectivityService: Lost connection (periodic check) - showing offline page');
            _showOfflinePage();
          } else {
            print('✅ ConnectivityService: Connection restored (periodic check)');
            _restorePreviousRoute();
          }
        }
      },
    );
  }

  @override
  void onClose() {
    _connectivitySubscription.cancel();
    _connectivityCheckTimer?.cancel();
    super.onClose();
  }
}