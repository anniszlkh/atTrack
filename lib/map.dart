import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:async';

class MapPage extends StatefulWidget {
  final String userId;

  const MapPage({super.key, required this.userId});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  List<Marker> markers = [];
  Timer? timer;

  @override
  void initState() {
    super.initState();
    fetchLocations();

    timer = Timer.periodic(const Duration(seconds: 10), (_) {
      fetchLocations();
    });
  }

  Future<void> fetchLocations() async {
    final url = Uri.parse(
      "https://attrack.skynue.com/api/get_latest_locations.php",
    );

    final res = await http.get(url);
    final data = json.decode(res.body);

    if (data["status"] == "success") {
      List newMarkers = [];

      for (var item in data["data"]) {
        newMarkers.add(
          Marker(
            point: LatLng(
              double.parse(item["latitude"]),
              double.parse(item["longitude"]),
            ),
            width: 40,
            height: 40,
            child: const Icon(
              Icons.person_pin_circle,
              color: Colors.red,
              size: 40,
            ),
          ),
        );
      }

      setState(() {
        markers = newMarkers.cast<Marker>();
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Live Employee Map")),
      body: FlutterMap(
        options: const MapOptions(
          initialCenter: LatLng(6.1248, 100.3678),
          initialZoom: 15,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.attendtrack_new',
            maxZoom: 19,
          ),
          MarkerLayer(markers: markers),
        ],
      ),
    );
  }
}