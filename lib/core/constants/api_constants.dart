class ApiConstants {
  ApiConstants._();

  static const String baseUrl   = 'https://taxigo-api.stevenngesera.online';
  static const String apiPrefix = '/api/v1';

  // Auth
  static const String sendOtp   = '$apiPrefix/auth/send-otp';
  static const String verifyOtp = '$apiPrefix/auth/verify-otp';
  static const String login     = '$apiPrefix/auth/login';
  static const String logout    = '$apiPrefix/auth/logout';
  static const String profile   = '$apiPrefix/auth/profile';

  // Driver
  static const String driverProfile   = '$apiPrefix/driver/profile';
  static const String driverStatus    = '$apiPrefix/driver/status';
  static const String driverLocation  = '$apiPrefix/driver/location';
  static const String driverCurrentRide = '$apiPrefix/driver/rides/current';

  static String driverAccept(int rideId)   => '$apiPrefix/driver/rides/$rideId/accept';
  static String driverArrive(int rideId)   => '$apiPrefix/driver/rides/$rideId/arrive';
  static String driverStart(int rideId)    => '$apiPrefix/driver/rides/$rideId/start';
  static String driverComplete(int rideId) => '$apiPrefix/driver/rides/$rideId/complete';
  static String driverCanTakeNext(int rideId) => '$apiPrefix/driver/rides/$rideId/can-take-next';

  // Messages
  static String messages(int rideId) => '$apiPrefix/rides/$rideId/messages';

  // Reverb WebSocket — direct connection to production Reverb server
  static const String reverbAppKey = 'mfrwm5yvbp7v86nnjdpu';
  static const String reverbHost   = 'taxigo-api.stevenngesera.online';
  static const int    reverbPort   = 6003;
  static const bool   reverbUseTls = true;

  // Timeouts (courts pour dev — erreurs visibles vite)
  static const Duration connectTimeout = Duration(seconds: 8);
  static const Duration receiveTimeout = Duration(seconds: 8);
}
