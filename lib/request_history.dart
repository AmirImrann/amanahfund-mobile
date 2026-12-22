
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class RequestHistory extends StatefulWidget {
  const RequestHistory({super.key});

  @override
  State<RequestHistory> createState() => _RequestHistoryState();
}

class _RequestHistoryState extends State<RequestHistory> {
  static const String baseUrl = 'http://192.168.1.201:8000';

  bool isLoading = true;
  String? errorMessage;
  List<dynamic> requests = [];

  @override
  void initState() {
    super.initState();
    fetchRequests();
  }

  // ==========================================
  // FETCH FUND REQUEST HISTORY
  // ==========================================

  Future<void> fetchRequests() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        if (!mounted) return;

        setState(() {
          errorMessage = 'Please log in again.';
          isLoading = false;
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
          requests = result['data'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() {
          errorMessage =
          'Unable to load requests (${response.statusCode}).';
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Connection failed. Please try again.';
        isLoading = false;
      });
    }
  }

  // ==========================================
  // STATUS COLOUR
  // ==========================================

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return const Color(0xFFBFF3DC);

      case 'rejected':
        return const Color(0xFFFFD8D8);

      case 'additional documents required':
        return const Color(0xFFFFE0B2);

      default:
        return const Color(0xFFFFF0C2);
    }
  }

  // ==========================================
  // PICK DOCUMENTS
  // ==========================================

  Future<List<PlatformFile>> pickDocuments() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      allowMultiple: true,
    );

    if (result == null) {
      return [];
    }

    return result.files;
  }

  // ==========================================
  // UPLOAD ADDITIONAL DOCUMENTS
  // ==========================================

  Future<bool> uploadAdditionalDocuments({
    required int fundRequestId,
    required List<PlatformFile> invoices,
    required List<PlatformFile> evidences,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        throw Exception('Please log in again.');
      }

      if (invoices.isEmpty && evidences.isEmpty) {
        throw Exception('Please select at least one document.');
      }

      final uri = Uri.parse(
        '$baseUrl/api/fund-requests/$fundRequestId/additional-documents',
      );

      final request = http.MultipartRequest('POST', uri);

      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      });

      // Attach additional invoices.
      for (final file in invoices) {
        if (file.path == null) {
          throw Exception('Unable to access ${file.name}. Please select it again.');
        }

        request.files.add(
          await http.MultipartFile.fromPath(
            'invoice_files[]',
            file.path!,
            filename: file.name,
          ),
        );
      }

      // Attach additional supporting documents.
      for (final file in evidences) {
        if (file.path == null) {
          throw Exception('Unable to access ${file.name}. Please select it again.');
        }

        request.files.add(
          await http.MultipartFile.fromPath(
            'evidence_files[]',
            file.path!,
            filename: file.name,
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      final result = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return true;
      } else {
        throw Exception(
          result['message'] ??
              'Upload failed (${response.statusCode}).',
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  // ==========================================
  // ADDITIONAL DOCUMENT UPLOAD DIALOG
  // ==========================================

  Future<void> showAdditionalUploadDialog(
      Map<String, dynamic> item,
      ) async {
    final int fundRequestId =
    int.parse(item['fund_request_id'].toString());

    List<PlatformFile> selectedInvoices = [];
    List<PlatformFile> selectedEvidences = [];

    bool uploading = false;

    await showDialog(
      context: context,
      barrierDismissible: !uploading,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Upload Additional Documents',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Please provide the additional documents requested by Admin.',
                      style: TextStyle(
                        color: Color(0xFF536070),
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // INVOICE DOCUMENTS
                    const Text(
                      'Invoices / Quotations',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    OutlinedButton.icon(
                      onPressed: uploading
                          ? null
                          : () async {
                        final files = await pickDocuments();

                        setDialogState(() {
                          selectedInvoices = files;
                        });
                      },
                      icon: const Icon(Icons.receipt_long),
                      label: const Text('Select Invoice Files'),
                    ),

                    ...selectedInvoices.map(
                          (file) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.insert_drive_file,
                          color: Color(0xFF00966E),
                        ),
                        title: Text(
                          file.name,
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: Colors.red,
                          ),
                          onPressed: uploading
                              ? null
                              : () {
                            setDialogState(() {
                              selectedInvoices.remove(file);
                            });
                          },
                        ),
                      ),
                    ),

                    const Divider(height: 28),

                    // SUPPORTING DOCUMENTS
                    const Text(
                      'Supporting Documents',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    OutlinedButton.icon(
                      onPressed: uploading
                          ? null
                          : () async {
                        final files = await pickDocuments();

                        setDialogState(() {
                          selectedEvidences = files;
                        });
                      },
                      icon: const Icon(Icons.attach_file),
                      label: const Text('Select Supporting Files'),
                    ),

                    ...selectedEvidences.map(
                          (file) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.insert_drive_file,
                          color: Color(0xFF00966E),
                        ),
                        title: Text(
                          file.name,
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: Colors.red,
                          ),
                          onPressed: uploading
                              ? null
                              : () {
                            setDialogState(() {
                              selectedEvidences.remove(file);
                            });
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Accepted formats: PDF, JPG, JPEG and PNG. Maximum 10 MB per file and 5 files per category.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: uploading
                      ? null
                      : () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00966E),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: uploading
                      ? null
                      : () async {
                    if (selectedInvoices.isEmpty &&
                        selectedEvidences.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please select at least one document.',
                          ),
                        ),
                      );
                      return;
                    }

                    setDialogState(() {
                      uploading = true;
                    });

                    try {
                      await uploadAdditionalDocuments(
                        fundRequestId: fundRequestId,
                        invoices: selectedInvoices,
                        evidences: selectedEvidences,
                      );

                      if (!mounted) return;

                      Navigator.pop(dialogContext);

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Additional documents uploaded successfully!',
                          ),
                          backgroundColor: Color(0xFF00966E),
                        ),
                      );

                      await fetchRequests();
                    } catch (e) {
                      setDialogState(() {
                        uploading = false;
                      });

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            e.toString().replaceFirst('Exception: ', ''),
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: uploading
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text('Upload Documents'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==========================================
  // BUILD REQUEST HISTORY PAGE
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF9),

      appBar: AppBar(
        title: const Text(
          'Request History',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          IconButton(
            onPressed: fetchRequests,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh requests',
          ),
        ],
      ),

      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : errorMessage != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 12),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: fetchRequests,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      )
          : requests.isEmpty
          ? const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.description_outlined,
                size: 60,
                color: Colors.grey,
              ),
              SizedBox(height: 12),
              Text(
                'No fund requests yet.',
                style: TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
      )
          : RefreshIndicator(
        onRefresh: fetchRequests,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final item = Map<String, dynamic>.from(
              requests[index],
            );

            final status =
            (item['approval_status'] ?? 'Pending')
                .toString();

            final title =
            (item['title'] ?? 'Untitled request')
                .toString();

            final amount = double.tryParse(
              (item['amount_requested'] ?? '0').toString(),
            ) ??
                0.0;

            final date =
                item['request_date']?.toString() ?? '';

            final adminFeedback =
            (item['admin_feedback'] ?? '').toString();

            final requiresDocuments =
                status.toLowerCase() ==
                    'additional documents required';

            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              elevation: 1,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),

              child: Padding(
                padding: const EdgeInsets.all(16),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.description_outlined,
                          color: Color(0xFF00966E),
                          size: 28,
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),

                        const SizedBox(width: 6),

                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: getStatusColor(status),
                              borderRadius:
                              BorderRadius.circular(20),
                            ),
                            child: Text(
                              status,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    Text(
                      'RM ${amount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF00966E),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Request ID: ${item['fund_request_id']}',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),

                    Text(
                      'Submitted: ${date.isEmpty ? 'Date unavailable' : date}',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),

                    if ((item['description'] ?? '')
                        .toString()
                        .isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        item['description'].toString(),
                        style: const TextStyle(
                          color: Color(0xFF536070),
                        ),
                      ),
                    ],

                    // ADMIN FEEDBACK
                    if (requiresDocuments &&
                        adminFeedback.isNotEmpty) ...[
                      const SizedBox(height: 16),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF5E5),
                          borderRadius:
                          BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFFFD699),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: Color(0xFFB76E00),
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Admin Feedback',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF995C00),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 8),

                            Text(
                              adminFeedback,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF654B2B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // ADDITIONAL DOCUMENT UPLOAD BUTTON
                    if (requiresDocuments) ...[
                      const SizedBox(height: 16),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            showAdditionalUploadDialog(item);
                          },
                          icon: const Icon(
                            Icons.upload_file,
                          ),
                          label: const Text(
                            'Upload Additional Documents',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                            const Color(0xFF00966E),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 13,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
