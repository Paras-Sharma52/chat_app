import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/auth_response_model.dart';
import '../models/user_model.dart';

abstract class AuthRepository {
  Future<AuthResponseModel> quickJoin(String name, {String? channelId});
  Future<AuthResponseModel> login(String username, String password);
  Future<UserModel> register(String username, String password, {String? fullName, String? email});
  Future<List<UserModel>> getAllUsers();
  Future<List<UserModel>> getUsersAndContacts(String userId);
}

class AuthRepositoryImpl implements AuthRepository {
  final ApiClient _apiClient;

  AuthRepositoryImpl(this._apiClient);

  @override
  Future<AuthResponseModel> quickJoin(String name, {String? channelId}) async {
    final payload = <String, dynamic>{'name': name};
    if (channelId != null && channelId.isNotEmpty) {
      payload['channelId'] = channelId;
    }

    try {
      final res = await _apiClient.post(ApiConstants.quickJoin, payload);
      if (res is Map<String, dynamic>) {
        final authRes = AuthResponseModel.fromJson(res);
        _apiClient.setToken(authRes.token);
        return authRes;
      }
      throw Exception('Invalid quick-join response format');
    } catch (e) {
      // In offline/demo mode, generate simulated Discord discriminator
      final randomTag = (1000 + (DateTime.now().millisecondsSinceEpoch % 9000)).toString();
      final simulatedUid = 'usr-${DateTime.now().millisecondsSinceEpoch}';
      final username = '$name#$randomTag';
      final authRes = AuthResponseModel(
        message: 'Quick join (Demo mode)',
        uid: simulatedUid,
        username: username,
        fullName: name,
        token: 'demo-jwt-token-$simulatedUid',
        channelId: channelId ?? 'ch-general',
        channelName: 'general',
      );
      _apiClient.setToken(authRes.token);
      return authRes;
    }
  }

  @override
  Future<AuthResponseModel> login(String username, String password) async {
    final payload = {'username': username, 'password': password};
    final res = await _apiClient.post(ApiConstants.login, payload);
    if (res is Map<String, dynamic>) {
      final token = res['token']?.toString() ?? '';
      _apiClient.setToken(token);
      return AuthResponseModel(
        message: res['message']?.toString() ?? 'Login successful',
        uid: res['uid']?.toString() ?? username,
        username: username,
        fullName: res['fullName']?.toString() ?? username,
        token: token,
      );
    }
    throw Exception('Login failed');
  }

  @override
  Future<UserModel> register(
    String username,
    String password, {
    String? fullName,
    String? email,
  }) async {
    final payload = {
      'username': username,
      'password': password,
      if (fullName != null) 'fullName': fullName,
      if (email != null) 'email': email,
    };
    final res = await _apiClient.post(ApiConstants.register, payload);
    if (res is Map<String, dynamic> && res.containsKey('user')) {
      return UserModel.fromJson(res['user']);
    }
    throw Exception('Registration failed');
  }

  @override
  Future<List<UserModel>> getAllUsers() async {
    try {
      final res = await _apiClient.get(ApiConstants.allUsers);
      if (res is List) {
        return res.map((u) => UserModel.fromJson(u)).toList();
      }
      return [];
    } catch (_) {
      return [
        UserModel(id: 'u1', username: 'Alex#1337', fullName: 'Alex', isOnline: true),
        UserModel(id: 'u2', username: 'Sarah#9021', fullName: 'Sarah', isOnline: true),
        UserModel(id: 'u3', username: 'DevBot#0001', fullName: 'DevBot', isOnline: true),
        UserModel(id: 'u4', username: 'David#4412', fullName: 'David', isOnline: false),
      ];
    }
  }

  @override
  Future<List<UserModel>> getUsersAndContacts(String userId) async {
    try {
      final res = await _apiClient.get(ApiConstants.usersAndContacts(userId));
      if (res is List) {
        return res.map((u) => UserModel.fromJson(u)).toList();
      }
      return await getAllUsers();
    } catch (_) {
      return await getAllUsers();
    }
  }
}
