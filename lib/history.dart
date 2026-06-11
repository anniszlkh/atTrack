import 'package:flutter/material.dart';
import 'main.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class HistoryScreen extends StatefulWidget {

  final String userId;

  const HistoryScreen({
    super.key,
    required this.userId,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {

  String selectedMonth =
  DateFormat('MM').format(DateTime.now());

  String selectedMonthName =
  DateFormat('MMMM').format(DateTime.now());

  List<AttendanceData> history = [];

  // ================= LOAD HISTORY =================
  Future<void> loadHistory() async {

    final url = Uri.parse(
      "https://attrack.skynue.com/api/get_attendance_history.php",
    );

    final response = await http.post(url, body: {
      "user_id": widget.userId,
    });

    print(response.body);

    final jsonData = json.decode(response.body);

    if (jsonData["status"] == "success") {

      setState(() {

        history = (jsonData["data"] as List)
            .map((e) => AttendanceData.fromJson(e))
            .toList();

      });
    }
  }

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  // ================= FILTER DATA =================
  List<AttendanceData> get filteredHistory {

    return history.where((data) {

      DateTime date = DateTime.parse(data.date);

      String month =
      DateFormat('MM').format(date);

      return month == selectedMonth;

    }).toList();
  }

  // ================= MONTH PICKER =================
  void showMonthPicker() {

    showModalBottomSheet(
      context: context,
      builder: (context) {

        return ListView(
          children: List.generate(12, (index) {

            String monthName = DateFormat('MMMM')
                .format(DateTime(2026, index + 1));

            return ListTile(
              title: Text(monthName),

              onTap: () {

                setState(() {

                  selectedMonth = (index + 1)
                      .toString()
                      .padLeft(2, '0');

                  selectedMonthName = monthName;

                });

                Navigator.pop(context);
              },
            );
          }),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      // ================= APPBAR =================
      appBar: AppBar(
        title: Row(
          children: [

            Text("Attendance History"),

            Spacer(),

            GestureDetector(
              onTap: showMonthPicker,

              child: Row(
                children: [

                  Text(
                    selectedMonthName,
                    style: TextStyle(fontSize: 14),
                  ),

                  Icon(Icons.arrow_drop_down),

                ],
              ),
            ),
          ],
        ),


        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),

      // ================= BODY =================
      body: filteredHistory.isEmpty

          ? Center(
        child: Text("No data yet"),
      )

          : ListView.builder(

        padding: EdgeInsets.all(16),

        itemCount: filteredHistory.length,

        itemBuilder: (context, index) {

          final data = filteredHistory[index];

          return Card(

            margin: EdgeInsets.only(bottom: 12),

            child: Padding(

              padding: EdgeInsets.all(12),

              child: Column(

                crossAxisAlignment:
                CrossAxisAlignment.start,

                children: [

                  Row(

                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,

                    children: [

                      Expanded(
                        child: Text(
                          "Date: ${DateFormat('dd/MM/yyyy').format(DateTime.parse(data.date))}",
                        ),
                      ),

                      Text(
                        "Total: ${data.total}",
                      ),
                    ],
                  ),

                  SizedBox(height: 6),

                  Text(

                    data.checkOut == null ||
                        data.checkOut.isEmpty
                        ? "Checked In (Ongoing)"
                        : "Completed",

                    style: TextStyle(

                      color:
                      data.checkOut == null ||
                          data.checkOut.isEmpty
                          ? Colors.orange
                          : const Color(0xFF7D1534),

                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  Divider(),

                  Row(

                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,

                    children: [

                      columnItem(
                        data.checkIn,
                        "Check In",
                      ),

                      columnItem(
                        data.checkOut,
                        "Check Out",
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ================= UI ITEM =================
  Widget columnItem(
      String value,
      String label,
      ) {

    return Column(
      children: [

        Icon(
          Icons.access_time,
          color: const Color(0xFF7D1534),
        ),

        SizedBox(height: 5),

        Text(
          value.isEmpty ? "-" : value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        Text(label),
      ],
    );
  }
}