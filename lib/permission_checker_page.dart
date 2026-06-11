import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/scheduler.dart';
import 'package:android_intent_plus/android_intent.dart';

class PermissionCheckerPage extends StatefulWidget {
  const PermissionCheckerPage({super.key});

  @override
  State<PermissionCheckerPage> createState() => _PermissionCheckerPageState();
}

class _PermissionCheckerPageState extends State<PermissionCheckerPage>
    with WidgetsBindingObserver {
  bool locationEnabled = false;
  LocationPermission permission = LocationPermission.denied;
  bool isChecking = true;
  bool batteryOptimized = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    checkAllPermissions();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {

    if (state == AppLifecycleState.resumed) {
      checkAllPermissions();
    }
  }

  @override
  void dispose() {

    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  Future<void> checkAllPermissions() async {

    locationEnabled =
    await Geolocator.isLocationServiceEnabled();

    permission =
    await Geolocator.checkPermission();

    if (mounted) {
      setState(() {
        isChecking = false;
      });

      if (isReadyToTrack){
        Navigator.pop(context);
      }
    }
  }

  Future<void> requestPermission() async {

    permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {

      permission = await Geolocator.requestPermission();

    }

    locationEnabled =
    await Geolocator.isLocationServiceEnabled();

    setState(() {});
  }

  Future<void> showLocationGuide() async {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Background Location Required"),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("For attendance tracking, please follow these steps:\n"),
              Text("1. In AtTrack app info, tap Permission"),
              Text("2. Tap into Location Permissions"),
              Text("3. Select 'Allow all the time'"),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                await Geolocator.openAppSettings();
              },
              child: const Text("Open Settings"),
            ),
          ],
        );
      },
    );
  }

  Future<void> openBatteryOptimizationSettings() async {

    const intent = AndroidIntent(
      action: 'android.settings.IGNORE_BATTERY_OPTIMIZATION_SETTINGS',
    );

    await intent.launch();
  }

  Future<void> showBatteryGuide() async {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Disable Battery Optimization"),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "To allow attendance tracking in the background, please follow these steps:\n",
              ),
              Text("1. Tap 'Open Settings'"),
              Text("2. Find AtTrack"),
              Text("3. Select 'Don't optimize'"),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);

                const intent = AndroidIntent(
                  action:
                  'android.settings.IGNORE_BATTERY_OPTIMIZATION_SETTINGS',
                );

                await intent.launch();
              },
              child: const Text("Open Settings"),
            ),
          ],
        );
      },
    );
  }

  bool get isReadyToTrack {
    return locationEnabled &&
        permission == LocationPermission.always;
  }

  Widget permissionCard(String title, bool ok, String desc, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(desc, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: onTap,
            child: const Text("Enable"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF7D1534),
      body: isChecking
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),

              // Location Service card
              permissionCard(
                "Location Service",
                locationEnabled,
                locationEnabled
                    ? "GPS is enabled"
                    : "Please turn ON location (GPS)",
                    () async {

                  await Geolocator.openLocationSettings();

                  Future.delayed(
                    const Duration(seconds: 2),
                        () {
                      checkAllPermissions();
                    },
                  );
                },
              ),

              // Location Permission card
              permissionCard(
                "Location Permission",
                permission == LocationPermission.always,
                permission == LocationPermission.always
                    ? "Allowed all the time"
                    : "Background location required",
                    () async {

                  await requestPermission();

                  if (permission != LocationPermission.always) {
                    showLocationGuide();
                  }

                },
              ),

              //Battery Optimisation
              permissionCard(
                "Battery Optimization",
                true,
                "Tap to open battery optimization settings",
                    () async {

                      await showBatteryGuide();

                },
              ),

              const Spacer(),

              // Disclaimer text
              Text(
                "Location permission and Turning Off Battery Optimization are required to verify attendance and enable employee tracking during working hours.",
                style: const TextStyle(color: Colors.white, fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),

              // Faded Continue button
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.3),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: isReadyToTrack
                    ? () {

                  Navigator.pop(context);

                }
                    : null, // disabled until ready
                child: const Text("Continue"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
