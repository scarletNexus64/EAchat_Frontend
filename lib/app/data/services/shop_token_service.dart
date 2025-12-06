import 'package:get/get.dart';
import 'package:eachat/app/data/provider/shop_token_provider.dart';

class ShopTokenService extends GetxService {
  final ShopTokenProvider _provider = Get.find<ShopTokenProvider>();

  final Map<String, int> _tokenCache = {};

  Future<int?> resolveToken(String token) async {
    try {
      if (_tokenCache.containsKey(token)) {
        return _tokenCache[token];
      }

      final response = await _provider.resolveToken(token);

      if (response.statusCode == 200 && response.body != null) {
        final userId = response.body['user_id'] as int?;

        if (userId != null) {
          _tokenCache[token] = userId;
          return userId;
        }
      }

      return null;
    } catch (e) {
      print('❌ Error resolving shop token: $e');
      return null;
    }
  }

  Future<String?> generateToken(int userId) async {
    try {
      final response = await _provider.generateToken(userId);

      if (response.statusCode == 200 && response.body != null) {
        final token = response.body['token'] as String?;

        if (token != null) {
          _tokenCache[token] = userId;
          return token;
        }
      }

      return null;
    } catch (e) {
      print('❌ Error generating shop token: $e');
      return null;
    }
  }
}
