import 'package:flutter/material.dart';
import 'main.dart';
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'login.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class DashboardScreen extends StatefulWidget {
  final Function(AttendanceData) onCheck;
  final AttendanceData? todayData;
  final String userId;
  final String companyId;
  final String username;

  DashboardScreen({required this.onCheck, this.todayData, required this.userId,
    required this.companyId, required this.username});

  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Timer? timer;
  Timer? trackingTimer;
  Timer? attendanceTimer;

  String checkInTime = "-";
  String checkOutTime = "-";
  bool isCheckedIn = false;

  String currentTime = "";
  String locationText = "";

  AttendanceData? todayAttendance;

  String currentStatus() {

    if (todayAttendance == null) {
      return "No Record";
    }

    // check in pending
    if (todayAttendance!.checkInStatus == "pending") {
      return "Pending";
    }

    // check out approved
    if (todayAttendance!.checkOutStatus == "approved") {
      return "Completed";
    }

    // check in approved / check out pending
    return "On-going";
  }

  Color getStatusColor() {

    if (todayAttendance == null) {
      return Colors.grey;
    }

    if (todayAttendance!.checkInStatus == "pending") {
      return Colors.orange;
    }

    if (todayAttendance!.checkOutStatus == "approved") {
      return Colors.green;
    }

    return Colors.blue;
  }

  // ================= LOCATION =================
  Future<Position> getLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception("Location service disabled");
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception("Permission denied");
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception("Permission permanently denied");
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 10),
    );
  }

  Future<String> getAddressFromLatLng(Position pos) async {
    List<Placemark> placemarks =
    await placemarkFromCoordinates(pos.latitude, pos.longitude);

    Placemark place = placemarks[0];

    return "${place.street}, ${place.subLocality}, ${place.locality}, "
        "${place.postalCode}, ${place.administrativeArea}, ${place.country}";
  }

  //================== LOC TRACKING ==============
  Future<void> sendLocation() async {

    try {

      Position pos = await getLocation();

      final url = Uri.parse(
        "https://attrack.skynue.com/api/update_location.php",
      );

      final response = await http.post(url, body: {
        "user_id": widget.userId,
        "latitude": pos.latitude.toString(),
        "longitude": pos.longitude.toString(),
      });

      print(response.body);

    } catch (e) {
      print("LOCATION ERROR: $e");
    }
  }

  void startTracking() {

    trackingTimer?.cancel();
    sendLocation();

    trackingTimer = Timer.periodic(
      Duration(seconds: 10),
          (timer) {

        sendLocation();

      },
    );

    print("TRACKING STARTED");
  }

  void stopTracking() {

    trackingTimer?.cancel();

    print("TRACKING STOPPED");
  }

  // ================= TIME CALC =================
  String calculateHours(String inTime, String outTime) {
    try {
      final format = DateFormat("HH:mm");

      final inDate = format.parse(inTime);
      final outDate = format.parse(outTime);

      final duration = outDate.difference(inDate);

      int hours = duration.inHours;
      int minutes = duration.inMinutes.remainder(60);

      return "${hours}h ${minutes}m";
    } catch (e) {
      return "0h 0m";
    }
  }

  // ================= INIT =================
  @override
  void initState() {
    super.initState();
    loadTodayAttendance();

    timer = Timer.periodic(Duration(seconds: 1), (t) {
      setState(() {
        currentTime =
            DateFormat('HH:mm:ss').format(DateTime.now());
      });
    });

    attendanceTimer = Timer.periodic(
      Duration(seconds: 3),
          (t) {
        loadTodayAttendance();
      },
    );
  }

  Future<void> loadTodayAttendance() async {

    final url = Uri.parse(
        "https://attrack.skynue.com/api/get_attendance.php"
    );

    final response = await http.post(url, body: {
      "user_id": widget.userId,
    });

    print("RAW RESPONSE:");
    print(response.body);

    if (response.body.isEmpty) {
      print("EMPTY RESPONSE");
      return;
    }

    final data = json.decode(response.body);
    print(data);

    if (data["status"] == "success") {

      setState(() {

        todayAttendance =
            AttendanceData.fromJson(data["data"]);

        checkInTime =
            todayAttendance!.checkIn ?? "-";

        checkOutTime =
            todayAttendance!.checkOut ?? "-";

        isCheckedIn =
            todayAttendance!.checkOut == null ||
                todayAttendance!.checkOut == "";

        //if(isCheckedIn && trackingTimer == null){
          //startTracking();
        //}
      });

    } else {

      setState(() {
        checkInTime = "-";
        checkOutTime = "-";
        isCheckedIn = false;
      });
    }
  }

  // ================= CHECK IN / OUT =================
  void handleCheck() async {
    try {

      Position pos = await getLocation();
      String address = await getAddressFromLatLng(pos);

      setState(() {
        locationText = address;
      });

      final url = Uri.parse(
        "https://attrack.skynue.com/api/save_attendances.php",
      );

      final response = await http.post(url, body: {
        "user_id": widget.userId,
        "company_id": widget.companyId,
        "location": address,
      });

      final data = json.decode(response.body);

      if (data["status"] == "success") {

        await loadTodayAttendance();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data["message"])),
        );

        if (data["type"] == "checkin") {
          //startTracking();
          setState(() {
            isCheckedIn = true;
            checkInTime = DateFormat('HH:mm').format(DateTime.now());
          });
        } else {
          //stopTracking();
          setState(() {
            isCheckedIn = false;
            checkOutTime = DateFormat('HH:mm').format(DateTime.now());
          });
        }

      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data["message"])),
        );
      }

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  // ================= DISPOSE =================
  @override
  void dispose() {
    timer?.cancel();
    trackingTimer?.cancel();
    attendanceTimer?.cancel();
    super.dispose();
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Attendance - ${widget.username}"),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => LoginPage()),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Text(
                currentTime,
                style: TextStyle(
                    fontSize: 32, fontWeight: FontWeight.bold),
              ),
              Text(DateFormat('dd MMM yyyy')
                  .format(DateTime.now())),

              SizedBox(height: 20),

              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: handleCheck,
                  borderRadius: BorderRadius.circular(75),
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      color: const Color(0x7DFF1534),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        isCheckedIn
                            ? "Check Out"
                            : "Check In",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18),
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(height: 20),

              Text("Location: $locationText"),

              Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceEvenly,
                children: [
                  infoItem(checkInTime, "Check In"),
                  infoItem(checkOutTime, "Check Out"),
                ],
              ),

              Container(
                margin: EdgeInsets.only(top: 20),
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Today's Status",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),

                    Container(
                      padding:
                      EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: getStatusColor(),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        currentStatus(),
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget infoItem(String time, String label) {
    return Column(
      children: [
        Icon(Icons.access_time,
            color: const Color(0xFF7D1534)),
        SizedBox(height: 5),
        Text(time,
            style:
            TextStyle(fontWeight: FontWeight.bold)),
        Text(label),
      ],
    );
  }
}