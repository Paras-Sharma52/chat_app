import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../repositories/websocket_service.dart';
import 'di_providers.dart';

class AuthState {
  final bool isLoading;
  final UserModel? user;
  final String? token;
  final String? error;

  const AuthState({
    this.isLoading = false,
    this.user,
    this.token,
    this.error,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    bool? isLoading,
    UserModel? user,
    String? token,
    String? error,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: clearUser ? null : (user ?? this.user),
      token: clearUser ? null : (token ?? this.token),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  final AuthRepository _authRepository;
  final WebSocketService _webSocketService;

  AuthController(this._authRepository, this._webSocketService)
      : super(
          AuthState(
            user: UserModel(
              id: 'guest-${DateTime.now().millisecondsSinceEpoch}',
              username: 'Guest#0001',
              fullName: 'Guest',
              isOnline: true,
            ),
          ),
        );

  Future<bool> quickJoin(String displayName, {String? channelId}) async {
    if (!mounted) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await _authRepository.quickJoin(displayName, channelId: channelId);
      final user = res.toUserModel();
      if (!mounted) return false;
      state = state.copyWith(
        isLoading: false,
        user: user,
        token: res.token,
      );

      // Connect STOMP WebSocket and listen for user-specific move events
      try {
        _webSocketService.connect();
        _webSocketService.subscribeToUserMovedQueue(user.username, (event) {
          // Handled via channel provider
        });
      } catch (_) {}

      return true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  Future<bool> login(String username, String password) async {
    if (!mounted) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await _authRepository.login(username, password);
      final user = res.toUserModel();
      if (!mounted) return false;
      state = state.copyWith(
        isLoading: false,
        user: user,
        token: res.token,
      );

      try {
        _webSocketService.connect();
      } catch (_) {}
      return true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  Future<bool> register(
    String username,
    String password, {
    String? fullName,
    String? email,
  }) async {
    if (!mounted) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _authRepository.register(
        username,
        password,
        fullName: fullName,
        email: email,
      );
      if (!mounted) return false;
      state = state.copyWith(
        isLoading: false,
        user: user,
        token: user.currentToken,
      );

      try {
        _webSocketService.connect();
      } catch (_) {}
      return true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  void logout() {
    try {
      _webSocketService.disconnect();
    } catch (_) {}
    if (mounted) {
      state = const AuthState();
    }
  }
}

final authProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  final ws = ref.watch(webSocketServiceProvider);
  return AuthController(repo, ws);
});
