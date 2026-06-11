import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class CreateAccountPage extends StatefulWidget {
  const CreateAccountPage({super.key});

  @override
  State<CreateAccountPage> createState() => _CreateAccountPageState();
}

class _CreateAccountPageState extends State<CreateAccountPage> {

  final usernameController = TextEditingController();
  final passwordController = TextEditingController();

  List<dynamic> companies = [];
  List<String> roles = ["Admin", "Employee", "PIC"];
  List<String> teams = ["A", "B", "C"];

  String? selectedCompany;
  String? selectedRole;
  String? selectedTeam;

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    fetchCompanies();
  }

  Future<void> fetchCompanies() async {
    final url = Uri.parse(
        "https://attrack.skynue.com/api/get_companies.php"
    );

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        setState(() {
          companies = json.decode(response.body);
        });
      }
    } catch (e) {
      print("Error loading companies: $e");
    }
  }

  Future<void> createAccount() async {
    if (usernameController.text.isEmpty ||
        passwordController.text.isEmpty ||
        selectedCompany == null ||
        selectedRole == null ||
        selectedTeam == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all fields")),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    final url = Uri.parse(
        "https://attrack.skynue.com/api/create_account.php"
    );

    try {
      final response = await http.post(url, body: {
        "username": usernameController.text,
        "password": passwordController.text,
        "company_id": selectedCompany!,
        "role": selectedRole!,
        "team": selectedTeam!,
      });

      final data = json.decode(response.body);

      setState(() {
        isLoading = false;
      });

      if (data["status"] == "success") {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data["message"])),
        );

        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data["message"])),
        );
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                children: [

                  const Text(
                    "Create Account",
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // USERNAME
                  TextField(
                    controller: usernameController,
                    decoration: const InputDecoration(
                      labelText: "Username",
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // PASSWORD
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: "Password",
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // COMPANY DROPDOWN
                  DropdownButtonFormField<String>(
                    value: selectedCompany,
                    decoration: const InputDecoration(
                      labelText: "Company",
                      border: OutlineInputBorder(),
                    ),
                    items: companies.map((c) {
                      return DropdownMenuItem(
                        value: c["id"].toString(),
                        child: Text(c["name"]),
                      );
                    }).toList(),
                    onChanged: (v) {
                      setState(() {
                        selectedCompany = v;
                      });
                    },
                  ),

                  const SizedBox(height: 12),

                  // ROLE
                  DropdownButtonFormField<String>(
                    value: selectedRole,
                    decoration: const InputDecoration(
                      labelText: "Role",
                      border: OutlineInputBorder(),
                    ),
                    items: roles.map((r) {
                      return DropdownMenuItem(
                        value: r,
                        child: Text(r),
                      );
                    }).toList(),
                    onChanged: (v) {
                      setState(() {
                        selectedRole = v;
                      });
                    },
                  ),

                  const SizedBox(height: 12),

                  // TEAM
                  DropdownButtonFormField<String>(
                    value: selectedTeam,
                    decoration: const InputDecoration(
                      labelText: "Team",
                      border: OutlineInputBorder(),
                    ),
                    items: teams.map((t) {
                      return DropdownMenuItem(
                        value: t,
                        child: Text(t),
                      );
                    }).toList(),
                    onChanged: (v) {
                      setState(() {
                        selectedTeam = v;
                      });
                    },
                  ),

                  const SizedBox(height: 20),

                  // BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : createAccount,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                      ),
                      child: isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text("Create Account", style: TextStyle(color: Colors.white),),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}