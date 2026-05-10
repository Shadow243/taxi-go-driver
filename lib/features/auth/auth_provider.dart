import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../../core/storage/secure_storage.dart';

// ─── State ────────────────────────────────────────────────────────────────────

class AuthState {
  final bool isAuthenticated;
  final bool isInitialized;
  final bool isLoading;
  final String? error;
  final String? phone;
  final int? userId;
  final String? userName;

  const AuthState({
    this.isAuthenticated = false,
    this.isInitialized = false,
    this.isLoading = false,
    this.error,
    this.phone,
    this.userId,
    this.userName,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isInitialized,
    bool? isLoading,
    String? error,
    String? phone,
    int? userId,
    String? userName,
    bool clearError = false,
  }) => AuthState(
    isAuthenticated: isAuthenticated ?? this.isAuthenticated,
    isInitialized:   isInitialized   ?? this.isInitialized,
    isLoading:       isLoading ?? this.isLoading,
    error:           clearError ? null : (error ?? this.error),
    phone:           phone ?? this.phone,
    userId:          userId ?? this.userId,
    userName:        userName ?? this.userName,
  );
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  final Dio _dio;
  final SecureStorage _storage;

  AuthNotifier(this._dio, this._storage) : super(const AuthState()) {
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final loggedIn = await _storage.isLoggedIn();
    if (loggedIn) {
      state = state.copyWith(
        isAuthenticated: true,
        isInitialized:   true,
        userName: await _storage.getUserName(),
        userId:   await _storage.getUserId(),
      );
    } else {
      state = state.copyWith(isInitialized: true);
    }
  }

  // ── Email / Password login (primary for testing) ──────────────────────────

  Future<void> loginWithEmail(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final resp = await _dio.post(ApiConstants.login, data: {
        'email':    email.trim(),
        'password': password,
      });

      // API wraps data: { success, message, data: { token, user, ... } }
      final payload = (resp.data['data'] as Map<String, dynamic>?)
          ?? (resp.data as Map<String, dynamic>);

      final token = payload['token'] as String?
          ?? payload['access_token'] as String?;
      final user  = payload['user'] as Map<String, dynamic>?;

      if (token == null) {
        state = state.copyWith(isLoading: false, error: 'Token manquant dans la réponse');
        return;
      }

      await _storage.saveToken(token);
      if (user != null) {
        await _storage.saveUserId(user['id'] as int);
        await _storage.saveUserName(user['name'] as String? ?? '');
      }

      state = state.copyWith(
        isAuthenticated: true,
        isLoading: false,
        userId:    user?['id'] as int?,
        userName:  user?['name'] as String?,
      );
    } on DioException catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _parseError(e, 'Email ou mot de passe incorrect'),
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Connexion impossible. Vérifiez le réseau.',
      );
    }
  }

  // ── OTP flow (for production when SMS is configured) ─────────────────────

  Future<void> sendOtp(String phone) async {
    // Normalize phone: add +243 if missing
    final normalized = phone.startsWith('+') ? phone : '+243$phone';
    state = state.copyWith(isLoading: true, clearError: true, phone: normalized);
    try {
      await _dio.post(ApiConstants.sendOtp, data: {
        'phone': normalized,
        'type':  'login',
      });
      state = state.copyWith(isLoading: false);
    } on DioException catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _parseError(e, 'Erreur lors de l\'envoi du code'),
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Connexion impossible. Vérifiez le réseau.',
      );
    }
  }

  Future<bool> verifyOtp(String otp) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final resp = await _dio.post(ApiConstants.verifyOtp, data: {
        'phone': state.phone,
        'code':  otp,          // le backend attend "code", pas "otp"
        'type':  'login',
        'role':  'driver',
      });
      // API wraps data: { success, message, data: { token, user, ... } }
      final payload = (resp.data['data'] as Map<String, dynamic>?)
          ?? (resp.data as Map<String, dynamic>);

      final token = payload['token'] as String?
          ?? payload['access_token'] as String?;
      final user  = payload['user'] as Map<String, dynamic>?;

      if (token != null) {
        await _storage.saveToken(token);
        if (user != null) {
          await _storage.saveUserId(user['id'] as int);
          await _storage.saveUserName(user['name'] as String? ?? '');
          await _storage.saveUserPhone(state.phone ?? '');
        }
        state = state.copyWith(
          isAuthenticated: true,
          isLoading: false,
          userId:   user?['id'] as int?,
          userName: user?['name'] as String?,
        );
        return true;
      }
      state = state.copyWith(isLoading: false, error: 'Code invalide');
      return false;
    } on DioException catch (e) {
      state = state.copyWith(
          isLoading: false,
          error: _parseError(e, 'Code invalide'));
      return false;
    } catch (e) {
      state = state.copyWith(
          isLoading: false, error: 'Connexion impossible.');
      return false;
    }
  }

  Future<void> logout() async {
    try { await _dio.post(ApiConstants.logout); } catch (_) {}
    await _storage.clearAll();
    state = const AuthState();
  }

  // ── Helper: safely extract error message from DioException ───────────────

  String _parseError(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map) {
      return (data['message'] as String?) ?? fallback;
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return 'Serveur injoignable. Vérifiez l\'URL de l\'API.';
    }
    if (e.type == DioExceptionType.connectionError) {
      return 'Pas de connexion réseau.';
    }
    return fallback;
  }
}

// ─── Provider ─────────────────────────────────────────────────────────────────

final authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    ref.read(dioProvider),
    ref.read(secureStorageProvider),
  );
});
