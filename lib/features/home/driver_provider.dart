import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../../core/storage/secure_storage.dart';
import '../rides/ride_model.dart';

// ─── State ────────────────────────────────────────────────────────────────────

class DriverState {
  final bool isOnline;
  final bool isLoading;
  final Position? currentPosition;
  final DriverRideRequest? pendingRequest; // incoming ride (waiting accept)
  final DriverActiveRide? activeRide;
  final double todayEarnings;
  final int todayRides;
  final String? error;

  const DriverState({
    this.isOnline = false,
    this.isLoading = false,
    this.currentPosition,
    this.pendingRequest,
    this.activeRide,
    this.todayEarnings = 0,
    this.todayRides = 0,
    this.error,
  });

  DriverState copyWith({
    bool? isOnline, bool? isLoading,
    Position? currentPosition,
    DriverRideRequest? pendingRequest,
    DriverActiveRide? activeRide,
    double? todayEarnings,
    int? todayRides,
    String? error,
    bool clearPending = false,
    bool clearError   = false,
    bool clearActive  = false,
  }) => DriverState(
    isOnline:        isOnline  ?? this.isOnline,
    isLoading:       isLoading ?? this.isLoading,
    currentPosition: currentPosition ?? this.currentPosition,
    pendingRequest:  clearPending ? null : (pendingRequest ?? this.pendingRequest),
    activeRide:      clearActive ? null : (activeRide ?? this.activeRide),
    todayEarnings:   todayEarnings ?? this.todayEarnings,
    todayRides:      todayRides ?? this.todayRides,
    error:           clearError ? null : (error ?? this.error),
  );
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class DriverNotifier extends StateNotifier<DriverState> {
  final Dio _dio;
  final SecureStorage _storage;

  WebSocketChannel? _ws;
  StreamSubscription? _wsSub;
  StreamSubscription? _gpsSub;
  String? _socketId;
  Timer? _locationTimer;

  DriverNotifier(this._dio, this._storage) : super(const DriverState()) {
    _loadCurrentRide();
  }

  // ── Load existing active ride on startup ────────────────────────────────────

  Future<void> _loadCurrentRide() async {
    try {
      final resp = await _dio.get(ApiConstants.driverCurrentRide);
      final data = resp.data['ride'];
      if (data != null) {
        state = state.copyWith(
            activeRide: DriverActiveRide.fromJson(data as Map<String, dynamic>),
            isOnline: true);
        await _connectReverb();
      }
    } catch (_) {}
  }

  // ── Toggle online/offline ───────────────────────────────────────────────────

  Future<void> toggleOnline() async {
    final goingOnline = !state.isOnline;
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      await _dio.post(ApiConstants.driverStatus,
          data: {'is_online': goingOnline});
      state = state.copyWith(isOnline: goingOnline, isLoading: false);

      if (goingOnline) {
        await _startLocationUpdates();
        await _connectReverb();
      } else {
        _stopLocationUpdates();
        await _disconnectReverb();
      }
    } catch (e) {
      state = state.copyWith(
          isLoading: false, error: 'Impossible de changer le statut.');
    }
  }

  // ── Accept ride ─────────────────────────────────────────────────────────────

  Future<void> acceptRide(int rideId) async {
    try {
      final resp = await _dio.post(ApiConstants.driverAccept(rideId));
      final rideData = resp.data['ride'] as Map<String, dynamic>?;
      state = state.copyWith(
        clearPending: true,
        activeRide: rideData != null
            ? DriverActiveRide.fromJson(rideData)
            : DriverActiveRide(
                id: rideId, status: 'arriving',
                pickupAddress: '', destinationAddress: '',
                pickupLat: 0, pickupLng: 0, destLat: 0, destLng: 0),
      );
    } catch (e) {
      state = state.copyWith(error: 'Course déjà prise.');
      _clearPendingAfterDelay();
    }
  }

  void declineRide() => state = state.copyWith(clearPending: true);

  // ── Ride flow ───────────────────────────────────────────────────────────────

  Future<void> markArrived() async {
    final id = state.activeRide?.id;
    if (id == null) return;
    await _dio.post(ApiConstants.driverArrive(id));
    state = state.copyWith(
        activeRide: state.activeRide?.copyWith(status: 'arrived'));
  }

  Future<void> startRide() async {
    final id = state.activeRide?.id;
    if (id == null) return;
    await _dio.post(ApiConstants.driverStart(id));
    state = state.copyWith(
        activeRide: state.activeRide?.copyWith(status: 'in_progress'));
  }

  Future<void> completeRide({double? actualPrice}) async {
    final id = state.activeRide?.id;
    if (id == null) return;
    await _dio.post(ApiConstants.driverComplete(id),
        data: {'actual_price': actualPrice});
    final earned = state.activeRide?.estimatedPrice ?? 0;
    state = state.copyWith(
      clearActive:   true,
      todayEarnings: state.todayEarnings + earned,
      todayRides:    state.todayRides + 1,
    );
  }

  // ── Location ────────────────────────────────────────────────────────────────

  Future<void> _startLocationUpdates() async {
    final perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied) return;

    _gpsSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10),
    ).listen((pos) {
      state = state.copyWith(currentPosition: pos);
      _sendLocationToApi(pos);
    });
  }

  void _stopLocationUpdates() {
    _gpsSub?.cancel();
    _gpsSub = null;
    _locationTimer?.cancel();
  }

  Future<void> _sendLocationToApi(Position pos) async {
    try {
      await _dio.put(ApiConstants.driverLocation, data: {
        'latitude': pos.latitude, 'longitude': pos.longitude,
      });
    } catch (_) {}
  }

  // ── Reverb WebSocket ────────────────────────────────────────────────────────

  Future<void> _connectReverb() async {
    debugPrint('[Reverb] _connectReverb called. _ws=${_ws != null ? "exists" : "null"}');
    if (_ws != null) {
      debugPrint('[Reverb] Already connected, skipping.');
      return;
    }
    final token = await _storage.getToken();
    final userId = await _storage.getUserId();
    debugPrint('[Reverb] token=${token != null ? "OK" : "NULL"} userId=$userId');
    if (token == null || userId == null) return;

    final scheme = ApiConstants.reverbUseTls ? 'wss' : 'ws';
    final uri = Uri.parse(
      '$scheme://${ApiConstants.reverbHost}:${ApiConstants.reverbPort}'
      '/app/${ApiConstants.reverbAppKey}'
      '?protocol=7&client=flutter-driver&version=1.0',
    );

    debugPrint('[Reverb] Connecting to $uri');
    _ws = WebSocketChannel.connect(uri);

    _wsSub = _ws!.stream.listen(
      (raw) {
        debugPrint('[Reverb RAW] $raw');
        _handleWsMessage(raw, token, userId);
      },
      onError: (e) => debugPrint('[Reverb ERROR] $e'),
      onDone:  ()  {
        debugPrint('[Reverb] Connection closed');
        _ws = null;
      },
    );
  }

  void _handleWsMessage(dynamic raw, String token, int userId) async {
    late Map<String, dynamic> json;
    try {
      json = jsonDecode(raw as String) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final event = json['event'] as String?;
    if (event == null) return;

    debugPrint('[Reverb] event=$event');

    switch (event) {
      case 'pusher:connection_established':
        final inner = jsonDecode(json['data'] as String) as Map<String, dynamic>;
        _socketId = inner['socket_id'] as String;
        debugPrint('[Reverb] Connected, socket_id=$_socketId');
        await _subscribeToDriverChannel(token, userId);

      case 'pusher:ping':
        _ws?.sink.add(jsonEncode({'event': 'pusher:pong', 'data': {}}));

      case 'pusher_internal:subscription_succeeded':
        debugPrint('[Reverb] ✅ Subscribed to channel: ${json['channel']}');

      case 'pusher:subscription_error':
        debugPrint('[Reverb] ❌ Subscription error: ${json['data']}');

      // Ride request from a passenger
      case 'ride.request':
        debugPrint('[Reverb] 🚗 Ride request received!');
        final data = _parseData(json['data']);
        state = state.copyWith(pendingRequest: DriverRideRequest.fromJson(data));

      // Ride cancelled / status changed
      case 'ride.status':
        final data   = _parseData(json['data']);
        final status = data['status'] as String?;
        if (status == 'cancelled') {
          state = state.copyWith(clearPending: true, clearActive: true);
        }
    }
  }

  Future<void> _subscribeToDriverChannel(String token, int userId) async {
    if (_socketId == null) return;
    try {
      debugPrint('[Reverb] Authenticating channel private-driver.$userId ...');
      final resp = await _dio.post(
        '/broadcasting/auth',
        data: {
          'socket_id':    _socketId,
          'channel_name': 'private-driver.$userId',
        },
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
      final auth = resp.data['auth'] as String;
      debugPrint('[Reverb] Auth OK, subscribing...');
      _ws?.sink.add(jsonEncode({
        'event': 'pusher:subscribe',
        'data': {'channel': 'private-driver.$userId', 'auth': auth},
      }));
    } on DioException catch (e) {
      debugPrint('[Reverb] ❌ Auth error: ${e.response?.statusCode} ${e.response?.data}');
    } catch (e) {
      debugPrint('[Reverb] ❌ Subscription error: $e');
    }
  }

  Future<void> _disconnectReverb() async {
    await _wsSub?.cancel();
    await _ws?.sink.close();
    _ws = null;
    _socketId = null;
  }

  Map<String, dynamic> _parseData(dynamic raw) {
    if (raw is String) {
      try { return jsonDecode(raw) as Map<String, dynamic>; } catch (_) {}
    }
    return raw as Map<String, dynamic>? ?? {};
  }

  void _clearPendingAfterDelay() {
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) state = state.copyWith(clearPending: true, clearError: true);
    });
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    _ws?.sink.close();
    _gpsSub?.cancel();
    _locationTimer?.cancel();
    super.dispose();
  }
}

// ─── Provider ─────────────────────────────────────────────────────────────────

final driverProvider =
    StateNotifierProvider<DriverNotifier, DriverState>((ref) {
  return DriverNotifier(
    ref.read(dioProvider),
    ref.read(secureStorageProvider),
  );
});
