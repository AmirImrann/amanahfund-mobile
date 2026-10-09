import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

//Page Imports
import 'submit_request.dart';
import 'upload_proof.dart';
import 'organization_login_page.dart';

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});

  static Future<void> logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();

    final token = prefs.getString('token');

    // Call Laravel logout API
    if (token != null) {
      try {
        await http.post(
          Uri.parse('http://10.0.2.2:8000/api/logout'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        );
      } catch (e) {
        // Continue logout even if API connection fails
      }
    }

    // Clear local login data
    await prefs.remove('token');
    await prefs.remove('user_id');
    await prefs.remove('name');
    await prefs.remove('email');
    await prefs.remove('role');

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const OrganizationLoginPage(),
      ),
          (route) => false,
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF9),

      // =========================
      // APP BAR
      // =========================
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 16,

        leading: Container(
          margin: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF0B9D8A),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.apartment_rounded,
            color: Colors.white,
            size: 20,
          ),
        ),

        title: const Text(
          "AmanahFund",
          style: TextStyle(
            color: Colors.black,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),

        actions: [
          Builder(
            builder: (context) {
              return IconButton(
                icon: const Icon(
                  Icons.menu,
                  color: Colors.black87,
                ),
                onPressed: () {
                  Scaffold.of(context).openDrawer();
                },
              );
            },
          ),
        ],
      ),

      // =========================
      // SIDE MENU
      // =========================
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      height: 45,
                      width: 45,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B9D8A),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.apartment_rounded,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(width: 12),

                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "AmanahFund",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          "Organization",
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const Divider(),

              _menuItem(
                context,
                Icons.dashboard_outlined,
                "Dashboard",
              ),

              _menuItem(
                context,
                Icons.description_outlined,
                "Submit Request",
              ),

              _menuItem(
                context,
                Icons.history,
                "Request History",
              ),

              _menuItem(
                context,
                Icons.upload_outlined,
                "Upload Proof",
              ),

              _menuItem(
                context,
                Icons.person_outline,
                "Profile",
              ),

              const Spacer(),

              const Divider(),

              _menuItem(
                context,
                Icons.logout,
                "Logout",
                isLogout: true,
              ),
            ],
          ),
        ),
      ),

      // =========================
      // DASHBOARD BODY
      // =========================
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            const Text(
              "Welcome, Organization",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              "Manage your fund requests and utilization.",
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 25),

            // =========================
            // TOTAL FUND REQUESTS
            // =========================
            _statCard(
              title: "Total Fund Requests",
              value: "2",
              icon: Icons.description_outlined,
              backgroundColor: const Color(0xFFD9F8EA),
              iconColor: const Color(0xFF009B75),
            ),

            const SizedBox(height: 20),

            // =========================
            // APPROVED
            // =========================
            _statCard(
              title: "Approved Requests",
              value: "1",
              icon: Icons.check_circle_outline,
              backgroundColor: const Color(0xFFDDF8FC),
              iconColor: const Color(0xFF0099B5),
            ),

            const SizedBox(height: 20),

            // =========================
            // PENDING
            // =========================
            _statCard(
              title: "Pending Requests",
              value: "0",
              icon: Icons.access_time,
              backgroundColor: const Color(0xFFFFF5D8),
              iconColor: const Color(0xFFED8500),
            ),

            const SizedBox(height: 20),

            // =========================
            // TOTAL APPROVED AMOUNT
            // =========================
            _statCard(
              title: "Total Approved Amount",
              value: "RM 5000",
              icon: Icons.check_circle_outline,
              backgroundColor: const Color(0xFFD9F8EA),
              iconColor: const Color(0xFF009B75),
            ),

            const SizedBox(height: 30),

            // =========================
            // SUBMIT REQUEST
            // =========================
            _actionCard(
              title: "Submit New Request",
              subtitle: "Request funding for your programs",
              icon: Icons.description_outlined,
              backgroundColor: const Color(0xFF00966E),
              textColor: Colors.white,

              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SubmitRequest(),
                  ),
                );
              },
            ),

            const SizedBox(height: 18),

            // =========================
            // UPLOAD PROOF
            // =========================
            _actionCard(
              title: "Upload Proof",
              subtitle: "Submit proof of fund utilization",
              icon: Icons.upload_outlined,
              backgroundColor: Colors.white,
              textColor: Colors.black,
              borderColor: const Color(0xFF51D8EF),

              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const UploadProof(),
                  ),
                );
              },
            ),

            const SizedBox(height: 18),

            // =========================
            // VIEW REQUESTS
            // =========================
            _actionCard(
              title: "View Requests",
              subtitle: "Track your request history",
              icon: Icons.access_time,
              backgroundColor: Colors.white,
              textColor: Colors.black,
              borderColor: const Color(0xFF70D9B1),
            ),

            const SizedBox(height: 30),

            // =========================
            // RECENT FUND REQUESTS
            // =========================
            _sectionTitle(
              "Recent Fund Requests",
              "View All",
            ),

            const SizedBox(height: 15),

            _requestCard(
              title: "School Supplies for 100 Students",
              amount: "RM 5000",
              date: "01/06/2026",
              status: "Approved",
              statusColor: const Color(0xFFBFF3DC),
            ),

            const SizedBox(height: 12),

            _requestCard(
              title: "Computer Lab Setup",
              amount: "RM 12000",
              date: "28/05/2026",
              status: "Rejected",
              statusColor: const Color(0xFFFFD8D8),
            ),

            const SizedBox(height: 30),

            // =========================
            // NOTIFICATIONS
            // =========================
            _sectionTitle(
              "Recent Notifications",
              "",
            ),

            const SizedBox(height: 15),

            _notificationCard(
              title: "Request Approved",
              message:
              'Your fund request "School Supplies for 100 Students" has been approved for RM 5,000.',
              date: "2 days ago",
              backgroundColor: const Color(0xFFE4FFF2),
            ),

            const SizedBox(height: 12),

            _notificationCard(
              title: "Upload Proof Required",
              message:
              "Please upload proof of utilization for approved request FR001.",
              date: "3 days ago",
              backgroundColor: const Color(0xFFE8FAFF),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // MENU ITEM
  // ==========================================================

  static Widget _menuItem(
      BuildContext context,
      IconData icon,
      String title, {
        bool isLogout = false,
      }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isLogout
            ? Colors.red
            : const Color(0xFF536070),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isLogout ? Colors.red : const Color(0xFF536070),
        ),
      ),
      onTap: () async {
        if (isLogout) {
          await logout(context);
        } else {
          Navigator.pop(context);
        }
      },
    );
  }

  // ==========================================================
  // STAT CARD
  // ==========================================================

  static Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required Color backgroundColor,
    required Color iconColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: iconColor.withOpacity(0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: iconColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 23,
            ),
          ),

          const SizedBox(height: 18),

          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: iconColor,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              color: iconColor,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // ACTION CARD
  // ==========================================================

  static Widget _actionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color backgroundColor,
    required Color textColor,
    Color? borderColor,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(15),
          border: borderColor != null
              ? Border.all(color: borderColor)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 45,
              color: textColor,
            ),

            const SizedBox(height: 20),

            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),

            const SizedBox(height: 15),

            Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // SECTION TITLE
  // ==========================================================

  static Widget _sectionTitle(
      String title,
      String action,
      ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),

        if (action.isNotEmpty)
          Text(
            action,
            style: const TextStyle(
              color: Color(0xFF00966E),
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }

  // ==========================================================
  // REQUEST CARD
  // ==========================================================

  static Widget _requestCard({
    required String title,
    required String amount,
    required String date,
    required String status,
    required Color statusColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: const TextStyle(
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Text(
            amount,
            style: const TextStyle(
              color: Color(0xFF536070),
            ),
          ),

          const SizedBox(height: 5),

          Text(
            date,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // NOTIFICATION CARD
  // ==========================================================

  static Widget _notificationCard({
    required String title,
    required String message,
    required String date,
    required Color backgroundColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF6EDDB5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF007A5E),
            ),
          ),

          const SizedBox(height: 8),

          Text(
            message,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF007A5E),
            ),
          ),

          const SizedBox(height: 8),

          Text(
            date,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF007A5E),
            ),
          ),
        ],
      ),
    );
  }
}