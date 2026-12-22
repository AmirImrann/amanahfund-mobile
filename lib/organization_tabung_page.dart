import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class OrganizationTabungPage extends StatefulWidget {
  const OrganizationTabungPage({super.key});

  @override
  State<OrganizationTabungPage> createState() =>
      _OrganizationTabungPageState();
}

class _OrganizationTabungPageState
    extends State<OrganizationTabungPage> {
  static const String baseUrl = 'http://192.168.1.201:8000';

  List<Map<String, dynamic>> tabungs = [];

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadTabungs();
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> loadTabungs() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final token = await getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Please log in again.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/organization/tabungs'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 30));

      final result = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw Exception(
          result['message'] ?? 'Unable to retrieve Tabungs.',
        );
      }

      final data = result['data'] as List;

      if (!mounted) return;

      setState(() {
        tabungs = data
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> createTabung() async {
    await showTabungDialog();
  }

  Future<void> editTabung(Map<String, dynamic> tabung) async {
    await showTabungDialog(tabung: tabung);
  }

  Future<void> showTabungDialog({
    Map<String, dynamic>? tabung,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _TabungDialog(
        tabung: tabung,
        onSave: (name, description, targetAmount) {
          return saveTabung(
            tabung: tabung,
            name: name,
            description: description,
            targetAmount: targetAmount,
          );
        },
      ),
    );

    if (!mounted) return;

    if (saved == true) {
      await loadTabungs();
    }
  }

  Future<bool> saveTabung({
    Map<String, dynamic>? tabung,
    required String name,
    required String description,
    required double? targetAmount,
  }) async {
    try {
      final token = await getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Please log in again.');
      }

      final isEditing = tabung != null;

      final uri = isEditing
          ? Uri.parse(
        '$baseUrl/api/organization/tabungs/${tabung['tabung_id']}',
      )
          : Uri.parse('$baseUrl/api/organization/tabungs');

      final payload = {
        'tabung_name': name,
        'description': description.isEmpty ? null : description,
        'target_amount': targetAmount,
      };

      final response = isEditing
          ? await http.put(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(payload),
      )
          : await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(payload),
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200 ||
          response.statusCode == 201) {
        showMessage(
          result['message']?.toString() ??
              'Tabung saved successfully.',
        );

        return true;
      }

      final errors = result['errors'];
      String message =
          result['message']?.toString() ?? 'Unable to save Tabung.';

      if (errors is Map && errors.isNotEmpty) {
        final firstError = errors.values.first;

        if (firstError is List && firstError.isNotEmpty) {
          message = firstError.first.toString();
        }
      }

      showMessage(message, isError: true);
      return false;
    } catch (e) {
      showMessage(
        'Unable to save Tabung. Please try again.',
        isError: true,
      );

      return false;
    }
  }

  Future<void> closeTabung(Map<String, dynamic> tabung) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Close Tabung?'),
        content: Text(
          'Are you sure you want to close "${tabung['tabung_name']}"?\n\n'
              'This Tabung will no longer accept new donations or fund requests. '
              'Its financial history and balance will be retained.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Close Tabung'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final token = await getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Please log in again.');
      }

      final response = await http.patch(
        Uri.parse(
          '$baseUrl/api/organization/tabungs/${tabung['tabung_id']}/close',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final result = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage(
          result['message']?.toString() ??
              'Tabung closed successfully.',
        );

        await loadTabungs();
      } else {
        showMessage(
          result['message']?.toString() ??
              'Unable to close Tabung.',
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;

      showMessage(
        'Unable to close Tabung. Please try again.',
        isError: true,
      );
    }
  }

  void showMessage(
      String message, {
        bool isError = false,
      }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? Colors.red
            : const Color(0xFF00966E),
      ),
    );
  }

  double numberValue(dynamic value) {
    return double.tryParse(value?.toString() ?? '0') ?? 0;
  }

  Widget buildTabungCard(Map<String, dynamic> tabung) {
    final isActive = tabung['status'] == 'Active';

    final totalDonation = numberValue(tabung['total_donation']);
    final totalAllocated = numberValue(tabung['total_allocated']);
    final availableBalance = numberValue(tabung['available_balance']);
    final target = numberValue(tabung['target_amount']);

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE5ECE9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 45,
                width: 45,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2F7EE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Color(0xFF00966E),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tabung['tabung_name']?.toString() ??
                          'Unnamed Tabung',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Tabung #${tabung['tabung_id']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? const Color(0xFFE3F8EC)
                      : const Color(0xFFFFE8E8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isActive ? 'Active' : 'Closed',
                  style: TextStyle(
                    color: isActive ? Colors.green : Colors.red,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          if ((tabung['description'] ?? '').toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                tabung['description'].toString(),
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 13,
                ),
              ),
            ),
          const Divider(),
          const SizedBox(height: 8),
          _balanceRow('Total Donations', totalDonation),
          _balanceRow('Total Allocated', totalAllocated),
          _balanceRow(
            'Available Balance',
            availableBalance,
            isHighlighted: true,
          ),
          if (target > 0) ...[
            const SizedBox(height: 10),
            _balanceRow('Target Amount', target),
            const SizedBox(height: 5),
            LinearProgressIndicator(
              value: (totalDonation / target).clamp(0.0, 1.0),
              backgroundColor: Colors.grey.shade200,
              color: const Color(0xFF00966E),
            ),
            const SizedBox(height: 5),
            Text(
              '${((totalDonation / target) * 100).clamp(0, 100).toStringAsFixed(1)}% of target',
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 11,
              ),
            ),
          ],
          if (isActive) ...[
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => editTabung(tabung),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Edit'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF00966E),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => closeTabung(tabung),
                    icon: const Icon(Icons.lock_outline, size: 17),
                    label: const Text('Close'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _balanceRow(
      String label,
      double amount, {
        bool isHighlighted = false,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isHighlighted
                  ? const Color(0xFF00966E)
                  : Colors.black54,
              fontWeight:
              isHighlighted ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            'RM ${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isHighlighted
                  ? const Color(0xFF00966E)
                  : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = tabungs
        .where((item) => item['status'] == 'Active')
        .length;

    final closedCount = tabungs
        .where((item) => item['status'] == 'Closed')
        .length;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Colors.black,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Manage Tabungs',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            onPressed: loadTabungs,
            icon: const Icon(
              Icons.refresh,
              color: Color(0xFF00966E),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: createTabung,
        backgroundColor: const Color(0xFF00966E),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'New Tabung',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF00966E),
        ),
      )
          : errorMessage != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 45,
              ),
              const SizedBox(height: 12),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: loadTabungs,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      )
          : RefreshIndicator(
        onRefresh: loadTabungs,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            18,
            20,
            18,
            100,
          ),
          children: [
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: const Color(0xFFE3F8EF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _summaryItem(
                      'Total Tabungs',
                      tabungs.length.toString(),
                    ),
                  ),
                  Expanded(
                    child: _summaryItem(
                      'Active',
                      activeCount.toString(),
                    ),
                  ),
                  Expanded(
                    child: _summaryItem(
                      'Closed',
                      closedCount.toString(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Your Tabungs',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (tabungs.isEmpty)
              Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 45,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No Tabungs available yet.',
                      style: TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Create your first Tabung using the button below.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...tabungs.map(buildTabungCard),
          ],
        ),
      ),
    );
  }

  Widget _summaryItem(String title, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: Color(0xFF006B51),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF38675A),
          ),
        ),
      ],
    );
  }
}

class _TabungDialog extends StatefulWidget {
  final Map<String, dynamic>? tabung;

  final Future<bool> Function(
      String name,
      String description,
      double? targetAmount,
      ) onSave;

  const _TabungDialog({
    this.tabung,
    required this.onSave,
  });

  @override
  State<_TabungDialog> createState() => _TabungDialogState();
}

class _TabungDialogState extends State<_TabungDialog> {
  late final TextEditingController nameController;
  late final TextEditingController descriptionController;
  late final TextEditingController targetController;

  bool isSaving = false;

  bool get isEditing => widget.tabung != null;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(
      text: widget.tabung?['tabung_name']?.toString() ?? '',
    );

    descriptionController = TextEditingController(
      text: widget.tabung?['description']?.toString() ?? '',
    );

    targetController = TextEditingController(
      text: widget.tabung?['target_amount']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    targetController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final name = nameController.text.trim();
    final description = descriptionController.text.trim();
    final targetText = targetController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a Tabung name.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    double? target;

    if (targetText.isNotEmpty) {
      target = double.tryParse(targetText);

      if (target == null || !target.isFinite || target <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid target amount.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    FocusScope.of(context).unfocus();

    setState(() {
      isSaving = true;
    });

    final success = await widget.onSave(
      name,
      description,
      target,
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        isSaving = false;
      });
    }
  }

  void cancel() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        isEditing ? 'Edit Tabung' : 'Create New Tabung',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Tabung Name',
                hintText: 'e.g. Education Fund',
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Describe the purpose of this Tabung',
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: targetController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Target Amount (RM)',
                hintText: 'e.g. 10000',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: isSaving ? null : cancel,
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: isSaving ? null : submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00966E),
            foregroundColor: Colors.white,
          ),
          child: isSaving
              ? const SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : Text(isEditing ? 'Save Changes' : 'Create'),
        ),
      ],
    );
  }
}