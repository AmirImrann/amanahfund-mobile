
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';

class SubmitRequest extends StatefulWidget {
  const SubmitRequest({super.key});

  @override
  State<SubmitRequest> createState() => _SubmitRequestState();
}

class _SubmitRequestState extends State<SubmitRequest> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController titleController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  static const String baseUrl = 'http://192.168.1.201:8000';

  String? selectedCategory;
  int? selectedTabungId;

  List<Map<String, dynamic>> tabungs = [];
  List<PlatformFile> invoiceFiles = [];
  List<PlatformFile> evidenceFiles = [];

  bool isLoadingTabungs = true;
  bool isSubmitting = false;
  String? tabungLoadError;

  final Map<String, int> categories = {
    'Education': 1,
    'Food': 2,
    'Healthcare': 3,
    'Infrastructure': 4,
    'Welfare': 5,
    'Others': 6,
  };

  @override
  void initState() {
    super.initState();
    loadTabungs();
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    amountController.dispose();
    super.dispose();
  }

  // LOAD ACTIVE TABUNGS FROM LARAVEL

  Future<void> loadTabungs() async {
    setState(() {
      isLoadingTabungs = true;
      tabungLoadError = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        throw Exception('Please log in again to load your Tabungs.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/organization/tabungs'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 30));

      final decoded = jsonDecode(response.body);

      if (response.statusCode != 200) {
        final message = decoded is Map
            ? decoded['message']?.toString()
            : null;

        throw Exception(message ?? 'Unable to load Tabungs.');
      }

      if (decoded is! Map || decoded['data'] is! List) {
        throw const FormatException(
          'Invalid Tabung response from server.',
        );
      }

      final loadedTabungs = (decoded['data'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .where((item) => item['tabung_id'] != null)
          .toList();

      if (!mounted) return;

      setState(() {
        tabungs = loadedTabungs;
        selectedTabungId = null;
        isLoadingTabungs = false;

        if (loadedTabungs.isEmpty) {
          tabungLoadError =
          'No active Tabung is available. Please contact your administrator.';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoadingTabungs = false;
        tabungLoadError =
            e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // SELECT INVOICE / QUOTATION FILES

  Future<void> pickInvoiceFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        allowMultiple: true,
      );

      if (result != null && mounted) {
        setState(() {
          invoiceFiles.addAll(result.files);
        });
      }
    } catch (e, stackTrace) {
      debugPrint('INVOICE PICKER ERROR: $e');
      debugPrint('$stackTrace');

      if (mounted) {
        showMessage('Invoice picker error: $e', isError: true);
      }
    }
  }

  // SELECT SUPPORTING DOCUMENTS

  Future<void> pickEvidenceFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        allowMultiple: true,
      );

      if (result != null && mounted) {
        setState(() {
          evidenceFiles.addAll(result.files);
        });
      }
    } catch (e, stackTrace) {
      debugPrint('EVIDENCE PICKER ERROR: $e');
      debugPrint('$stackTrace');

      if (mounted) {
        showMessage('Evidence picker error: $e', isError: true);
      }
    }
  }

  void removeInvoiceFile(int index) {
    setState(() {
      invoiceFiles.removeAt(index);
    });
  }

  void removeEvidenceFile(int index) {
    setState(() {
      evidenceFiles.removeAt(index);
    });
  }

  // SHOW MESSAGE

  void showMessage(String message, {bool isError = false}) {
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

  // SUBMIT FUND REQUEST

  Future<void> submitRequest() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (selectedTabungId == null) {
      showMessage('Please select a Tabung.', isError: true);
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) {
      showMessage(
        'Please log in again to submit your request.',
        isError: true,
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/fund-requests'),
      );

      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      });

      // Selected Tabung
      request.fields['tabung_id'] = selectedTabungId.toString();

      // Fund request information
      request.fields['category_id'] =
          categories[selectedCategory]!.toString();

      request.fields['title'] = titleController.text.trim();

      request.fields['description'] =
          descriptionController.text.trim();

      request.fields['amount_requested'] =
          double.parse(amountController.text.trim()).toString();

      // Invoice / quotation attachments
      for (final file in invoiceFiles) {
        if (file.path == null) {
          throw Exception(
            'Cannot access invoice file: ${file.name}',
          );
        }

        request.files.add(
          await http.MultipartFile.fromPath(
            'invoice_files[]',
            file.path!,
            filename: file.name,
          ),
        );
      }

      // Supporting evidence attachments
      for (final file in evidenceFiles) {
        if (file.path == null) {
          throw Exception(
            'Cannot access supporting document: ${file.name}',
          );
        }

        request.files.add(
          await http.MultipartFile.fromPath(
            'evidence_files[]',
            file.path!,
            filename: file.name,
          ),
        );
      }

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 60),
      );

      final response = await http.Response.fromStream(
        streamedResponse,
      );

      final result =
      jsonDecode(response.body) as Map<String, dynamic>;

      if (!mounted) return;

      if (response.statusCode == 201) {
        titleController.clear();
        descriptionController.clear();
        amountController.clear();

        setState(() {
          selectedCategory = null;
          selectedTabungId = null;
          invoiceFiles.clear();
          evidenceFiles.clear();
        });

        showMessage(
          result['message']?.toString() ??
              'Fund request submitted successfully.',
        );
      } else {
        final errors = result['errors'];

        String message =
            result['message']?.toString() ??
                'Unable to submit fund request.';

        if (errors is Map && errors.isNotEmpty) {
          final firstError = errors.values.first;

          if (firstError is List && firstError.isNotEmpty) {
            message = firstError.first.toString();
          }
        }

        showMessage(message, isError: true);
      }
    } catch (e) {
      if (!mounted) return;

      String message;

      if (e is http.ClientException) {
        message =
        'Cannot connect to the server. Check your connection.';
      } else if (e is FormatException) {
        message =
        'Unexpected server response. Please try again.';
      } else if (e.toString().contains('TimeoutException')) {
        message = 'Upload timed out. Please try again.';
      } else {
        message =
        'Request failed. Check the server and try again.';
      }

      showMessage(message, isError: true);
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  // BUILD SCREEN

  @override
  Widget build(BuildContext context) {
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
          'Submit Fund Request',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // INTRODUCTION
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDFF9EE),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.description_outlined,
                        color: Color(0xFF00966E),
                        size: 40,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Request Funding',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF006B51),
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Submit a request for funding for your organization programme or activity.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF38675A),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // TABUNG SELECTION
                const Text(
                  'Select Tabung',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),

                if (isLoadingTabungs)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFE0E7E5),
                      ),
                    ),
                    child: const Row(
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF00966E),
                          ),
                        ),
                        SizedBox(width: 12),
                        Text('Loading your active Tabungs...'),
                      ],
                    ),
                  )
                else if (tabungLoadError != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4E5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFFFD59A),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tabungLoadError!,
                          style: const TextStyle(
                            color: Color(0xFF8A5200),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed:
                          isSubmitting ? null : loadTabungs,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                else
                  DropdownButtonFormField<int>(
                    value: selectedTabungId,
                    isExpanded: true,
                    decoration: _inputDecoration(
                      hint: 'Choose the Tabung for this request',
                      icon: Icons.account_balance_wallet_outlined,
                    ),
                    items: tabungs.map((tabung) {
                      final id = int.tryParse(
                        tabung['tabung_id'].toString(),
                      );

                      final name =
                          tabung['tabung_name']?.toString() ??
                              'Unnamed Tabung';

                      final balance = double.tryParse(
                        tabung['available_balance']?.toString() ??
                            '0',
                      ) ??
                          0;

                      return DropdownMenuItem<int>(
                        value: id,
                        child: Text(
                          '$name  •  RM ${balance.toStringAsFixed(2)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).where((item) => item.value != null).toList(),
                    onChanged: isSubmitting
                        ? null
                        : (value) {
                      setState(() {
                        selectedTabungId = value;
                      });
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'Please select a Tabung';
                      }
                      return null;
                    },
                  ),

                const SizedBox(height: 20),

                // REQUEST TITLE
                const Text(
                  'Request Title',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: titleController,
                  decoration: _inputDecoration(
                    hint: 'e.g. School Supplies for Students',
                    icon: Icons.title,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a request title';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                // CATEGORY
                const Text(
                  'Category',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  isExpanded: true,
                  decoration: _inputDecoration(
                    hint: 'Select category',
                    icon: Icons.category_outlined,
                  ),
                  items: categories.keys.map((category) {
                    return DropdownMenuItem<String>(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: isSubmitting
                      ? null
                      : (value) {
                    setState(() {
                      selectedCategory = value;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please select a category';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                // AMOUNT REQUESTED
                const Text(
                  'Amount Requested',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: amountController,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _inputDecoration(
                    hint: 'e.g. 5000',
                    icon: Icons.payments_outlined,
                    prefixText: 'RM ',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter the amount';
                    }

                    final amount =
                    double.tryParse(value.trim());

                    if (amount == null ||
                        !amount.isFinite ||
                        amount <= 0) {
                      return 'Please enter a valid amount';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                // DESCRIPTION
                const Text(
                  'Description',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: descriptionController,
                  maxLines: 5,
                  decoration: _inputDecoration(
                    hint:
                    'Explain how the requested funds will be used...',
                    icon: Icons.description_outlined,
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a description';
                    }
                    return null;
                  },
                ),

                // INVOICE / QUOTATION UPLOAD
                const SizedBox(height: 25),
                const Text(
                  'Invoice / Quotation',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Optional - Upload invoices or supplier quotations.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 10),
                uploadButton(
                  label: 'Upload Invoice / Quotation',
                  icon: Icons.receipt_long_outlined,
                  onPressed: pickInvoiceFiles,
                ),
                ...invoiceFiles.asMap().entries.map((entry) {
                  return selectedFileTile(
                    file: entry.value,
                    onRemove: () {
                      removeInvoiceFile(entry.key);
                    },
                  );
                }),

                // SUPPORTING DOCUMENT UPLOAD
                const SizedBox(height: 25),
                const Text(
                  'Supporting Documents',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Optional - Upload proposals, budgets or other supporting documents.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 10),
                uploadButton(
                  label: 'Upload Supporting Documents',
                  icon: Icons.attach_file,
                  onPressed: pickEvidenceFiles,
                ),
                ...evidenceFiles.asMap().entries.map((entry) {
                  return selectedFileTile(
                    file: entry.value,
                    onRemove: () {
                      removeEvidenceFile(entry.key);
                    },
                  );
                }),

                const SizedBox(height: 25),

                // INFORMATION BOX
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8FAFF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF8BDDEA),
                    ),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Color(0xFF0084A0),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Your request will be reviewed by the administrator before funds are allocated. Document uploads are optional.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF006C80),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                // SUBMIT BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed:
                    isSubmitting ? null : submitRequest,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00966E),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                      const Color(0xFF83BDAA),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: isSubmitting
                        ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Text(
                      'Submit Request',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // UPLOAD BUTTON

  Widget uploadButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: isSubmitting ? null : onPressed,
        icon: Icon(
          icon,
          color: const Color(0xFF00966E),
        ),
        label: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF00966E),
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          side: const BorderSide(
            color: Color(0xFF00966E),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  // SELECTED FILE DISPLAY

  Widget selectedFileTile({
    required PlatformFile file,
    required VoidCallback onRemove,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F7F1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.insert_drive_file_outlined,
            color: Color(0xFF00966E),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              file.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          IconButton(
            onPressed: isSubmitting ? null : onRemove,
            icon: const Icon(
              Icons.close,
              color: Colors.red,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  // INPUT DECORATION

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    String? prefixText,
    bool alignLabelWithHint = false,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefixText,
      prefixIcon: Icon(
        icon,
        color: const Color(0xFF7A8793),
      ),
      alignLabelWithHint: alignLabelWithHint,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: Color(0xFF00966E),
        ),
      ),
    );
  }
}
