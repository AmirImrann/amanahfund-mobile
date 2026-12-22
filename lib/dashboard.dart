import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

//Page Imports
import 'submit_request.dart';
import 'upload_proof.dart';
import 'organization_login_page.dart';
import 'request_history.dart';
import 'organization_profile_page.dart';
import 'organization_tabung_page.dart';

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});

  static Future<void> logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();

    final token = prefs.getString('token');

    // Call Laravel logout API
    if (token != null) {
      try {
        await http.post(
          Uri.parse('http:// 192.168.1.201:8000/api/logout'),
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
                  Icons.account_balance_wallet_outlined,
                  "Manage Tabungs",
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
        body: const DashboardContent()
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
          color: isLogout
              ? Colors.red
              : const Color(0xFF536070),
        ),
      ),
      onTap: () async {
        if (isLogout) {
          await logout(context);
        } else {
          Navigator.pop(context);

          if (title == 'Profile') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const OrganizationProfilePage(),
              ),
            );
          }
          else if (title == 'Manage Tabungs') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const OrganizationTabungPage(),
              ),
            );
          }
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

class DashboardContent extends StatefulWidget {
  const DashboardContent({super.key});

  @override
  State<DashboardContent> createState() => _DashboardContentState();
}

class _DashboardContentState extends State<DashboardContent> {
  static const String baseUrl = 'http://192.168.1.201:8000';

  List<dynamic> requests = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchRequests();
  }

  Future<void> fetchRequests() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        if (!mounted) return;
        setState(() {
          isLoading = false;
          errorMessage = 'Please log in again.';
        });
        return;
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/fund-requests'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);

        setState(() {
          requests = List<dynamic>.from(result['data'] ?? []);
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
          errorMessage =
          'Unable to load requests (${response.statusCode}).';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = 'Connection failed. Please try again.';
      });
    }
  }

  int countStatus(String status) {
    return requests.where((request) {
      return (request['approval_status'] ?? 'Pending')
          .toString()
          .toLowerCase() ==
          status.toLowerCase();
    }).length;
  }

  double get approvedAmount {
    return requests.fold<double>(0, (total, request) {
      final status =
      (request['approval_status'] ?? '').toString().toLowerCase();

      if (status != 'approved') return total;

      return total +
          (double.tryParse(
            request['amount_requested']?.toString() ?? '',
          ) ??
              0);
    });
  }

  String money(double amount) {
    return 'RM ${amount.toStringAsFixed(2)}';
  }

  Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return const Color(0xFFBFF3DC);
      case 'rejected':
        return const Color(0xFFFFD8D8);
      default:
        return const Color(0xFFFFF0C2);
    }
  }

  void openPage(Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recentRequests = requests.take(2).toList();

    return RefreshIndicator(
      onRefresh: fetchRequests,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Welcome banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFD9F8EA),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome back,',
                  style: TextStyle(color: Color(0xFF536070)),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Organization',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF123E35),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'TOTAL FUND REQUESTS',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF536070),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isLoading ? '...' : '${requests.length}',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00966E),
                  ),
                ),
                const Text(
                  'Requests submitted by your organization',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF536070),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'Request Overview',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          if (isLoading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (errorMessage != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: fetchRequests,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            )
          else ...[
              Row(
                children: [
                  Expanded(
                    child: _summaryCard(
                      'Pending',
                      countStatus('Pending').toString(),
                      Icons.schedule,
                      const Color(0xFFED8500),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _summaryCard(
                      'Approved',
                      countStatus('Approved').toString(),
                      Icons.check_circle_outline,
                      const Color(0xFF0099B5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _summaryCard(
                      'Rejected',
                      countStatus('Rejected').toString(),
                      Icons.cancel_outlined,
                      const Color(0xFFD9534F),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _summaryCard(
                      'Approved Amount',
                      money(approvedAmount),
                      Icons.account_balance_wallet_outlined,
                      const Color(0xFF00966E),
                    ),
                  ),
                ],
              ),
            ],

          const SizedBox(height: 24),

          const Text(
            'Quick Actions',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _quickAction(
                  'Submit Request',
                  Icons.add_box_outlined,
                  true,
                      () => openPage(const SubmitRequest()),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _quickAction(
                  'History',
                  Icons.history,
                  false,
                      () => openPage(const RequestHistory()),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _quickAction(
                  'Upload Proof',
                  Icons.camera_alt_outlined,
                  false,
                      () => openPage(const UploadProof()),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Requests',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () => openPage(const RequestHistory()),
                child: const Text(
                  'View All',
                  style: TextStyle(color: Color(0xFF00966E)),
                ),
              ),
            ],
          ),

          if (!isLoading && errorMessage == null && requests.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'No fund requests yet. Submit your first request to get started.',
                textAlign: TextAlign.center,
              ),
            ),

          ...recentRequests.map((request) {
            final title =
            (request['title'] ?? 'Untitled request').toString();
            final status =
            (request['approval_status'] ?? 'Pending').toString();
            final amount = double.tryParse(
              request['amount_requested']?.toString() ?? '',
            ) ??
                0;

            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.description_outlined,
                  color: Color(0xFF00966E),
                ),
                title: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(money(amount)),
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor(status),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
                onTap: () => openPage(const RequestHistory()),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _summaryCard(
      String title,
      String value,
      IconData icon,
      Color iconColor,
      ) {
    return Container(
      constraints: const BoxConstraints(minHeight: 120),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: iconColor.withOpacity(0.20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 25),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: iconColor,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF536070),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickAction(
      String title,
      IconData icon,
      bool primary,
      VoidCallback onTap,
      ) {
    return Material(
      color: primary ? const Color(0xFF00966E) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 100),
          padding: const EdgeInsets.symmetric(
            horizontal: 6,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: primary
                  ? const Color(0xFF00966E)
                  : const Color(0xFF70D9B1),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 28,
                color: primary ? Colors.white : const Color(0xFF00966E),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: primary ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
