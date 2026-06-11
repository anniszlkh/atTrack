import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: false,
      isForegroundMode: true,
      foregroundServiceNotificationId: 888,
      initialNotificationTitle: "Attendance Tracking",
      initialNotificationContent: "Location tracking is active",
    ),
    iosConfiguration: IosConfiguration(),
  );
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) {

  DartPluginRegistrant.ensureInitialized();

  Timer.periodic(
    const Duration(minutes: 1),
        (timer) async {

      if (service is AndroidServiceInstance) {
        bool isRunning = await service.isForegroundService();

        if (!isRunning) {
          timer.cancel();
          return;
        }
      }

      try {

        Position pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );

        final prefs = await SharedPreferences.getInstance();
        String userId = prefs.getString("user_id") ?? "";

        if (userId.isEmpty) {
          print("NO USER ID");
          return;
        }

        await http.post(
          Uri.parse(
            "https://attrack.skynue.com/api/update_location.php",
          ),
          body: {
            "user_id": userId,
            "latitude": pos.latitude.toString(),
            "longitude": pos.longitude.toString(),
          },
        );

        print("LOCATION SENT");

      } catch (e) {
        print("TRACK ERROR: $e");
      }
    },
  );

  service.on("stopService").listen((event) {
    service.stopSelf();
  });
}