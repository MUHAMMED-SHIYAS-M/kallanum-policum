/// Application-wide networking, gameplay, and UI constants.
class AppConstants {
  AppConstants._();

  static const int tcpPort = 45454;
  static const int udpDiscoveryPort = 45455;
  static const String nsdServiceType = '_kallanumpolicum._tcp.';

  static const int minPlayers = 4;
  static const int defaultMaxPlayers = 10;
  static const int maxConfigurablePlayers = 20;

  static const List<int> roundCountOptions = [5, 10, 0]; // 0 = Unlimited
  static const List<int> roundDurationOptions = [0, 30, 45, 60, 90]; // 0 = Unlimited

  static const Duration heartbeatInterval = Duration(seconds: 4);
  static const Duration discoveryInterval = Duration(seconds: 2);
  static const Duration roomStaleThreshold = Duration(seconds: 9);
}
