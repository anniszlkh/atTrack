import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';

class ApprovalPage extends StatefulWidget {
  final String companyId;

  const ApprovalPage({
    super.key,
    required this.companyId,
  });

  @override
  State<ApprovalPage> createState() => ApprovalPageState();
}

class ApprovalPageState extends State<ApprovalPage> {

  String selectedType = "Clock In";
  List data = [];

  @override
  void initState() {
    super.initState();
    loadAttendance();

    Future.delayed(const Duration(seconds: 2), autoRefresh);
  }

  void autoRefresh() async {
    await loadAttendance();
    Future.delayed(const Duration(seconds: 2), autoRefresh);
  }

  Future<void> loadAttendance() async {

    final url = Uri.parse(
      "https://attrack.skynue.com/api/get_pending_attendance.php",
    );

    final response = await http.post(
      url,
      body: {
        "company_id": widget.companyId,
      },
    );

    final result = json.decode(response.body);

    setState(() {
      data = result["data"] ?? [];
    });
  }

  Future<void> updateStatus(
      String id,
      String status,
      String type,
      [String reason = ""]
      ) async {

    final url = Uri.parse(
      "https://attrack.skynue.com/api/update_attendance_status.php",
    );

    await http.post(url, body: {
      "id": id,
      "status": status,
      "type": type,
      "reason": reason
    });

    await loadAttendance();
  }

  Future<void> showRejectDialog(
      String id,
      String type,
      ) async {
    TextEditingController reasonController =
    TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Reject Attendance"),

          content: TextField(
            controller: reasonController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: "Enter rejection reason",
              border: OutlineInputBorder(),
            ),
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

                if (reasonController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        "Please enter a reason",
                      ),
                    ),
                  );
                  return;
                }

                await updateStatus(
                  id,
                  "rejected",
                  type,
                  reasonController.text.trim(),
                );

                Navigator.pop(context);
              },
              child: const Text("Submit"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {

    List filteredData = data.where((e) {

      // ================= CLOCK IN =================
      if (selectedType == "Clock In") {

        return e["check_in"] != null &&
            e["check_in_status"] == "pending";
      }

      // ================= CLOCK OUT =================
      return e["check_out"] != null &&
          e["check_out_status"] == "pending";

    }).toList();

    return Scaffold(

      appBar: AppBar(
        title: const Text("PIC Approval"),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),

      body: Column(
        children: [

          // TOGGLE
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: selectedType == "Clock In"
                        ? const Color(0xFF7D1534)
                        : Colors.grey,
                  ),
                  onPressed: () {
                    setState(() {
                      selectedType = "Clock In";
                    });
                  },
                  child: const Text("Clock In",
                      style: TextStyle(color: Colors.white)),
                ),

                const SizedBox(width: 12),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: selectedType == "Clock Out"
                        ? const Color(0xFF7D1534)
                        : Colors.grey,
                  ),
                  onPressed: () {
                    setState(() {
                      selectedType = "Clock Out";
                    });
                  },
                  child: const Text("Clock Out",
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filteredData.length,
              itemBuilder: (context, index) {

                final item = filteredData[index];

                String currentStatus =
                selectedType == "Clock In"
                    ? (item["check_in_status"] ?? "pending")
                    : (item["check_out_status"] ?? "pending");

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      )
                    ],
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [

                          Text(
                            item["username"] ?? "",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: currentStatus == "approved"
                                  ? Colors.green
                                  : currentStatus == "rejected"
                                  ? Colors.red
                                  : Colors.orange,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              currentStatus,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 12),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      Text(
                        "Date: ${DateFormat('dd MMM yyyy').format(DateTime.parse(item["attendance_date"]))}",
                      ),
                      if (selectedType == "Clock In") ...[
                        Text("In: ${item["check_in"] ?? "-"}"),
                      ] else ...[
                        Text("Out: ${item["check_out"] ?? "-"}"),
                      ],
                      if (selectedType == "Clock In") ...[
                        Text("Location: ${item["check_in_location"] ?? "-"}"),
                      ] else ...[
                        Text("Location: ${item["check_out_location"] ?? "-"}"),
                      ],

                      const SizedBox(height: 12),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [

                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green),
                            onPressed: () {
                              updateStatus(
                                item["id"].toString(),
                                "approved",
                                selectedType == "Clock In"
                                    ? "checkin"
                                    : "checkout",
                              );
                            },
                            child: const Text("Approve",
                                style: TextStyle(color: Colors.white)),
                          ),

                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                            onPressed: () {
                              showRejectDialog(
                                item["id"].toString(),
                                selectedType == "Clock In" ? "checkin" : "checkout",
                              );
                            },
                            child: const Text("Reject", style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}