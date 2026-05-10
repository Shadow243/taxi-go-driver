import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/dio_client.dart';
import '../../core/storage/secure_storage.dart';

// ─── Model ────────────────────────────────────────────────────────────────────

class DriverProfile {
  final int? id;
  final String? name;
  final String? email;
  final String? phone;
  final String? avatar;
  final String? createdAt;
  final String? vehicleType;
  final String? vehicleBrand;
  final String? vehicleModel;
  final String? vehicleColor;
  final String? plateNumber;
  final double rating;
  final int totalRides;

  const DriverProfile({
    this.id,
    this.name,
    this.email,
    this.phone,
    this.avatar,
    this.createdAt,
    this.vehicleType,
    this.vehicleBrand,
    this.vehicleModel,
    this.vehicleColor,
    this.plateNumber,
    this.rating = 5.0,
    this.totalRides = 0,
  });

  factory DriverProfile.fromJson(Map<String, dynamic> j) {
    final dp = j['driver_profile'] as Map<String, dynamic>?;
    return DriverProfile(
      id:           j['id'] as int?,
      name:         j['name'] as String?,
      email:        j['email'] as String?,
      phone:        j['phone'] as String?,
      avatar:       j['avatar'] as String?,
      createdAt:    j['created_at'] as String?,
      vehicleType:  dp?['vehicle_type'] as String?,
      vehicleBrand: dp?['vehicle_brand'] as String?,
      vehicleModel: dp?['vehicle_model'] as String?,
      vehicleColor: dp?['vehicle_color'] as String?,
      plateNumber:  dp?['plate_number'] as String?,
      rating:       (dp?['rating'] as num?)?.toDouble() ?? 5.0,
      totalRides:   (dp?['total_rides'] as int?) ?? 0,
    );
  }

  String get initials {
    if (name == null || name!.trim().isEmpty) return '?';
    final parts = name!.trim().split(' ');
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  String get vehicleDisplay {
    final parts = [vehicleColor, vehicleBrand, vehicleModel].whereType<String>();
    return parts.isEmpty ? (vehicleType ?? 'Véhicule') : parts.join(' ');
  }

  DriverProfile copyWith({
    String? name, String? email, String? phone, String? avatar,
  }) => DriverProfile(
    id: id, createdAt: createdAt,
    name:   name   ?? this.name,
    email:  email  ?? this.email,
    phone:  phone  ?? this.phone,
    avatar: avatar ?? this.avatar,
    vehicleType: vehicleType, vehicleBrand: vehicleBrand,
    vehicleModel: vehicleModel, vehicleColor: vehicleColor,
    plateNumber: plateNumber, rating: rating, totalRides: totalRides,
  );
}

// ─── State ────────────────────────────────────────────────────────────────────

class ProfileState {
  final DriverProfile? profile;
  final bool loading;
  final bool saving;
  final String? error;

  const ProfileState({
    this.profile, this.loading = false, this.saving = false, this.error,
  });

  ProfileState copyWith({
    DriverProfile? profile, bool? loading, bool? saving, String? error,
    bool clearError = false,
  }) => ProfileState(
    profile: profile ?? this.profile,
    loading: loading ?? this.loading,
    saving:  saving  ?? this.saving,
    error:   clearError ? null : (error ?? this.error),
  );
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class ProfileNotifier extends StateNotifier<ProfileState> {
  final Dio _dio;
  final SecureStorage _storage;

  ProfileNotifier(this._dio, this._storage) : super(const ProfileState()) {
    fetch();
  }

  Future<void> fetch() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final resp = await _dio.get('/api/v1/auth/profile');
      final raw  = resp.data['data'] as Map<String, dynamic>?
          ?? resp.data as Map<String, dynamic>;
      final profile = DriverProfile.fromJson(raw);
      // Persist name for the dashboard greeting
      await _storage.saveUserName(profile.name ?? '');
      state = state.copyWith(profile: profile, loading: false);
    } catch (e) {
      state = state.copyWith(loading: false, error: _msg(e));
    }
  }

  Future<bool> update({String? name, String? email, String? phone}) async {
    state = state.copyWith(saving: true, clearError: true);
    try {
      final data = <String, dynamic>{};
      if (name  != null && name  != state.profile?.name)  data['name']  = name;
      if (email != null && email != state.profile?.email) data['email'] = email;
      if (phone != null && phone != state.profile?.phone) data['phone'] = phone;

      if (data.isNotEmpty) {
        await _dio.put('/api/v1/user/profile', data: data);
      }
      await fetch();
      state = state.copyWith(saving: false);
      return true;
    } catch (e) {
      state = state.copyWith(saving: false, error: _msg(e));
      return false;
    }
  }

  Future<bool> uploadAvatar(XFile file) async {
    state = state.copyWith(saving: true, clearError: true);
    try {
      final bytes    = await file.readAsBytes();
      final formData = FormData.fromMap({
        'avatar': MultipartFile.fromBytes(bytes, filename: file.name),
      });
      await _dio.post(
        '/api/v1/user/avatar',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      await fetch();
      state = state.copyWith(saving: false);
      return true;
    } catch (e) {
      state = state.copyWith(saving: false, error: _msg(e));
      return false;
    }
  }

  String _msg(dynamic e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map) return data['message'] as String? ?? 'Erreur serveur';
    }
    return e.toString();
  }
}

// ─── Provider ─────────────────────────────────────────────────────────────────

final profileProvider =
    StateNotifierProvider<ProfileNotifier, ProfileState>((ref) {
  return ProfileNotifier(
    ref.read(dioProvider),
    ref.read(secureStorageProvider),
  );
});
