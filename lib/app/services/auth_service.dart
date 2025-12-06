import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:eachat/app/utils/constants.dart';

class AuthService extends GetxService {
  final GetStorage _storage = GetStorage();
  
  // Observable properties
  final _isLoggedIn = false.obs;
  final _token = ''.obs;
  final _userId = 0.obs;
  final _user = {}.obs;
  
  // Getters
  bool get isLoggedIn => _isLoggedIn.value;
  String get token => _token.value;
  int get userId => _userId.value;
  Map<dynamic, dynamic> get user => _user;
  
  @override
  void onInit() {
    super.onInit();
    _loadAuthData();
  }
  
  void _loadAuthData() {
    _token.value = _storage.read(Constants.tokenKey) ?? '';
    _userId.value = _storage.read(Constants.userIdKey) ?? 0;
    _user.value = _storage.read(Constants.userKey) ?? {};
    _isLoggedIn.value = _token.value.isNotEmpty;
  }
  
  Future<void> saveAuthData({
    required String token,
    required int userId,
    required Map<String, dynamic> user,
  }) async {
    await _storage.write(Constants.tokenKey, token);
    await _storage.write(Constants.userIdKey, userId);
    await _storage.write(Constants.userKey, user);
    
    _token.value = token;
    _userId.value = userId;
    _user.value = user;
    _isLoggedIn.value = true;
  }
  
  Future<void> updateToken(String newToken) async {
    await _storage.write(Constants.tokenKey, newToken);
    _token.value = newToken;
  }
  
  Future<void> updateUser(Map<String, dynamic> user) async {
    await _storage.write(Constants.userKey, user);
    _user.value = user;
  }
  
  Future<void> logout() async {
    await _storage.remove(Constants.tokenKey);
    await _storage.remove(Constants.userIdKey);
    await _storage.remove(Constants.userKey);
    
    _token.value = '';
    _userId.value = 0;
    _user.clear();
    _isLoggedIn.value = false;
    
    // Navigate to login
    Get.offAllNamed('/login');
  }
  
  bool hasValidToken() {
    return _token.value.isNotEmpty;
  }
  
  Map<String, String> getAuthHeaders() {
    if (_token.value.isNotEmpty) {
      return {
        'Authorization': 'Bearer ${_token.value}',
        'Content-Type': 'application/json',
      };
    }
    return {'Content-Type': 'application/json'};
  }
}