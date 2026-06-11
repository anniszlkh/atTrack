import 'package:flutter/material.dart';
import 'dashboard.dart';
import 'history.dart';
//import 'map.dart';
import 'login.dart';
import 'approval.dart';
import 'package:intl/intl.dart';
import 'background_tracking.dart';
import 'permission_checker_page.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {

  WidgetsFlutterBinding.ensureInitialized();

  await initializeService();

  runApp(MyApp());
}

class AttendanceData {
  String date;
  String checkIn;
  String checkOut;
  String total;
  bool isCheckedOut;
  String status;
  String username;
  String location;
  String id;
  String checkInStatus;
  String checkOutStatus;

  AttendanceData({
    required this.date,
    required this.checkIn,
    required this.checkOut,
    required this.total,
    required this.username,
    required this.location,
    required this.id,
    required this.checkInStatus,
    required this.checkOutStatus,
    this.isCheckedOut = false,
    this.status = "pending",
  });

  factory AttendanceData.fromJson(Map<String, dynamic> json) {
    return AttendanceData(
      date: json["attendance_date"] ?? "",
      checkIn: json["check_in"] ?? "",
      checkOut: json["check_out"] ?? "",
      total: json["total_hours"] ?? "",
      username: json["username"] ?? "",
      location: json["check_in_location"] ?? "",
      id: json["id"].toString(),

      checkInStatus: json["check_in_status"] ?? "pending",
      checkOutStatus: json["check_out_status"] ?? "pending",
    );
  }
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'SFPro',
        primaryColor: const Color(0xFF7D1534),
        scaffoldBackgroundColor: Colors.white,
      ),
      home: SplashCheck(),
    );
  }
}

class SplashCheck extends StatefulWidget {
  @override
  State<SplashCheck> createState() => _SplashCheckState();
}

class _SplashCheckState extends State<SplashCheck> {

  @override
  void initState() {
    super.initState();
    checkLogin();
  }

  Future<void> checkLogin() async {
    final prefs = await SharedPreferences.getInstance();

    bool remember = prefs.getBool("remember_me") ?? false;

    if (remember) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => HomePage(
            userId: prefs.getString("user_id") ?? "",
            companyId: prefs.getString("company_id") ?? "",
            username: prefs.getString("username") ?? "",
            role: prefs.getString("role") ?? "",
          ),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => LoginPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class HomePage extends StatefulWidget {
  final String userId;
  final String companyId;
  final String username;
  final String role;

  const HomePage({
    super.key,
    required this.userId,
    required this.companyId,
    required this.username,
    required this.role,
  });

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {

  int _currentIndex = 0;
  //late final List<Widget> screens;
  List<Widget> screens = [];

  List<AttendanceData> history = [];

  AttendanceData? getTodayRecord() {
    String today = DateFormat('dd/MM/yyyy').format(DateTime.now());

    try {
      return history.firstWhere((e) => e.date == today);
    } catch (e) {
      return null;
    }
  }

  void addRecord(AttendanceData data) {
    setState(() {
      int index = history.indexWhere((e) => e.date == data.date);

      if (index == -1) {
        history.insert(0, data);
      } else {
        history[index] = data;
      }
    });
  }

  Future<void> saveUserId() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString("user_id", widget.userId);
  }

  Future<void> initSetup() async {
    await saveUserId();

    screens = [
      DashboardScreen(
        onCheck: addRecord,
        todayData: getTodayRecord(),
        userId: widget.userId,
        companyId: widget.companyId,
        username: widget.username,
      ),

      HistoryScreen(userId: widget.userId),

      //MapPage(userId: widget.userId),

      ApprovalPage(companyId: widget.companyId),
    ];

    setState(() {});
  }

  Future<void> checkPermissions() async {

    bool locationEnabled =
    await Geolocator.isLocationServiceEnabled();

    LocationPermission permission =
    await Geolocator.checkPermission();

    if (!locationEnabled ||
        permission != LocationPermission.always) {

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const PermissionCheckerPage(),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    initSetup();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      checkPermissions();
    });

    screens = [
      DashboardScreen(
        onCheck: addRecord,
        todayData: getTodayRecord(),
        userId: widget.userId,
        companyId: widget.companyId,
        username: widget.username,
      ),
      HistoryScreen(
        userId: widget.userId,
      ),
      //MapPage(userId: widget.userId),
    ];
    if (widget.role == "Admin" || widget.role == "PIC") {
      screens.add(
        ApprovalPage(
          companyId: widget.companyId,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: const Color(0xFF7D1534),
        unselectedItemColor: Colors.grey,
        onTap: (index) async {

          setState(() {
            _currentIndex = index;
          });
        },
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: "",
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.list),
            label: "",
          ),
          //BottomNavigationBarItem(
            //icon: Icon(Icons.location_city),
            //label: "",
          //),
          if (widget.role == 'Admin' || widget.role == 'PIC')
            const BottomNavigationBarItem(
              icon: Icon(Icons.check_box_outlined),
              label: "",
            ),
        ],
      ),
    );
  }
}