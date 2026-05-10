// ─── Incoming ride request (shown to driver before accepting) ─────────────────

class DriverRideRequest {
  final int rideId;
  final String code;
  final String pickupAddress;
  final double pickupLat, pickupLng;
  final String destinationAddress;
  final double? estimatedPrice;
  final double? distanceKm;
  final String? passengerNote;
  final DateTime? expiresAt;

  const DriverRideRequest({
    required this.rideId,
    required this.code,
    required this.pickupAddress,
    required this.pickupLat,
    required this.pickupLng,
    required this.destinationAddress,
    this.estimatedPrice,
    this.distanceKm,
    this.passengerNote,
    this.expiresAt,
  });

  factory DriverRideRequest.fromJson(Map<String, dynamic> j) =>
      DriverRideRequest(
        rideId:             j['ride_id'] as int,
        code:               j['code'] as String? ?? '',
        pickupAddress:      j['pickup_address'] as String? ?? '',
        pickupLat:          (j['pickup_latitude'] as num?)?.toDouble() ?? 0,
        pickupLng:          (j['pickup_longitude'] as num?)?.toDouble() ?? 0,
        destinationAddress: j['destination_address'] as String? ?? '',
        estimatedPrice:     (j['estimated_price'] as num?)?.toDouble(),
        distanceKm:         (j['distance_km'] as num?)?.toDouble(),
        passengerNote:      j['passenger_note'] as String?,
        expiresAt:          j['expires_at'] != null
            ? DateTime.tryParse(j['expires_at'] as String)
            : null,
      );
}

// ─── Active ride (after accepting) ───────────────────────────────────────────

class DriverActiveRide {
  final int id;
  final String status; // arriving | arrived | in_progress
  final String pickupAddress, destinationAddress;
  final double pickupLat, pickupLng, destLat, destLng;
  final double estimatedPrice;
  final String? passengerName, passengerPhone, passengerAvatar;
  final String? code;

  const DriverActiveRide({
    required this.id,
    required this.status,
    required this.pickupAddress,
    required this.destinationAddress,
    required this.pickupLat,
    required this.pickupLng,
    required this.destLat,
    required this.destLng,
    this.estimatedPrice = 0,
    this.passengerName,
    this.passengerPhone,
    this.passengerAvatar,
    this.code,
  });

  factory DriverActiveRide.fromJson(Map<String, dynamic> j) {
    final passenger = j['passenger'] as Map<String, dynamic>?;
    return DriverActiveRide(
      id:                 j['id'] as int,
      status:             j['status'] as String? ?? 'arriving',
      pickupAddress:      j['pickup_address'] as String? ?? '',
      destinationAddress: j['destination_address'] as String? ?? '',
      pickupLat:          (j['pickup_latitude'] as num?)?.toDouble() ?? 0,
      pickupLng:          (j['pickup_longitude'] as num?)?.toDouble() ?? 0,
      destLat:            (j['destination_latitude'] as num?)?.toDouble() ?? 0,
      destLng:            (j['destination_longitude'] as num?)?.toDouble() ?? 0,
      estimatedPrice:     (j['estimated_price'] as num?)?.toDouble() ?? 0,
      passengerName:      passenger?['name'] as String?,
      passengerPhone:     passenger?['phone'] as String?,
      passengerAvatar:    passenger?['avatar'] as String?,
      code:               j['code'] as String?,
    );
  }

  DriverActiveRide copyWith({String? status}) => DriverActiveRide(
    id: id, status: status ?? this.status,
    pickupAddress: pickupAddress, destinationAddress: destinationAddress,
    pickupLat: pickupLat, pickupLng: pickupLng,
    destLat: destLat, destLng: destLng,
    estimatedPrice: estimatedPrice,
    passengerName: passengerName, passengerPhone: passengerPhone,
    passengerAvatar: passengerAvatar, code: code,
  );
}
