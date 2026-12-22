
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UploadProof extends StatefulWidget {
  const UploadProof({super.key});

  @override
  State<UploadProof> createState() => _UploadProofState();
}

class _UploadProofState extends State<UploadProof> {
  static const String baseUrl = 'http://192.168.1.201:8000';

  final ImagePicker _picker = ImagePicker();
  final TextEditingController descriptionController =
  TextEditingController();

  File? selectedImage;
  int? selectedRequestId;

  List<Map<String, dynamic>> approvedRequests = [];

  bool isLoadingRequests = true;
  bool isSubmitting = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchApprovedRequests();
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> fetchApprovedRequests() async {
    if (!mounted) return;

    setState(() {
      isLoadingRequests = true;
      errorMessage = null;
    });

    try {
      final token = await getToken();

      if (token == null || token.isEmpty) {
        if (!mounted) return;

        setState(() {
          errorMessage = 'Your session has expired. Please log in again.';
          isLoadingRequests = false;
        });
        return;
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/approved-requests'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final result = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = List<Map<String, dynamic>>.from(
          (result['data'] as List? ?? []).map(
                (item) => Map<String, dynamic>.from(item),
          ),
        );

        setState(() {
          approvedRequests = data;

          // Clear selection if it is no longer approved/available.
          if (!data.any(
                (item) =>
            item['fund_request_id'] == selectedRequestId,
          )) {
            selectedRequestId = null;
          }

          isLoadingRequests = false;
        });
      } else {
        setState(() {
          errorMessage = result['message']?.toString() ??
              'Unable to load approved requests '
                  '(${response.statusCode}).';
          isLoadingRequests = false;
        });
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        errorMessage =
        'Connection failed. Please check your Laravel server.';
        isLoadingRequests = false;
      });
    }
  }

  Future<void> takePhoto() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1600,
      );

      if (image != null && mounted) {
        setState(() {
          selectedImage = File(image.path);
        });
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to open the camera. Please try again.',
          ),
        ),
      );
    }
  }

  Future<void> submitProof() async {
    if (selectedRequestId == null ||
        selectedImage == null ||
        descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select an approved request, take a photo, '
                'and enter a description.',
          ),
        ),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final token = await getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Your session has expired. Please log in again.');
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/proofs'),
      );

      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      });

      request.fields['fund_request_id'] =
          selectedRequestId.toString();
      request.fields['description'] =
          descriptionController.text.trim();

      request.files.add(
        await http.MultipartFile.fromPath(
          'image_proof',
          selectedImage!.path,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(
        streamedResponse,
      );

      Map<String, dynamic> result = {};

      try {
        result = Map<String, dynamic>.from(
          jsonDecode(response.body),
        );
      } catch (_) {
        // Handle unexpected non-JSON responses below.
      }

      if (!mounted) return;

      if (response.statusCode == 201) {
        setState(() {
          selectedImage = null;
          selectedRequestId = null;
          descriptionController.clear();
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message'] ?? 'Proof uploaded successfully.',
            ),
            backgroundColor: const Color(0xFF00966E),
          ),
        );

        await fetchApprovedRequests();
      } else if (response.statusCode == 422) {
        final errors = result['errors'];

        String message =
            result['message'] ?? 'Please check your submitted information.';

        if (errors is Map && errors.isNotEmpty) {
          final firstError = errors.values.first;
          if (firstError is List && firstError.isNotEmpty) {
            message = firstError.first.toString();
          }
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message']?.toString() ??
                  'Upload failed (${response.statusCode}).',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  @override
  void dispose() {
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Upload Proof',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          IconButton(
            onPressed:
            isLoadingRequests ? null : fetchApprovedRequests,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh approved requests',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Upload Proof of Fund Utilization',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Submit photographic proof for an approved fund request.',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 25),

            const Text(
              'Fund Request',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),

            if (isLoadingRequests)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(
                    color: Color(0xFF00966E),
                  ),
                ),
              )
            else if (errorMessage != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: fetchApprovedRequests,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              )
            else if (approvedRequests.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFB5E8D2),
                    ),
                  ),
                  child: const Text(
                    'No approved fund requests are available yet. '
                        'Once your request is approved, it will appear here.',
                    style: TextStyle(
                      color: Color(0xFF35675A),
                      fontSize: 13,
                    ),
                  ),
                )
              else
                DropdownButtonFormField<int>(
                  value: selectedRequestId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    hintText: 'Select an approved request',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: approvedRequests.map((request) {
                    final id = int.parse(
                      request['fund_request_id'].toString(),
                    );
                    final title =
                        request['title']?.toString() ??
                            'Untitled request';

                    return DropdownMenuItem<int>(
                      value: id,
                      child: Text(
                        'FR$id - $title',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: isSubmitting
                      ? null
                      : (value) {
                    setState(() {
                      selectedRequestId = value;
                    });
                  },
                ),

            const SizedBox(height: 25),

            const Text(
              'Proof Image',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),

            GestureDetector(
              onTap: isSubmitting ? null : takePhoto,
              child: Container(
                width: double.infinity,
                height: 220,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: const Color(0xFF0B9D8A),
                  ),
                ),
                child: selectedImage == null
                    ? const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.camera_alt_outlined,
                      size: 55,
                      color: Color(0xFF0B9D8A),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Tap to take a photo',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Camera only',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                )
                    : ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Image.file(
                    selectedImage!,
                    width: double.infinity,
                    height: 220,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),

            if (selectedImage != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: isSubmitting
                      ? null
                      : () {
                    setState(() {
                      selectedImage = null;
                    });
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove photo'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                  ),
                ),
              ),

            const SizedBox(height: 20),

            const Text(
              'Description',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),

            TextField(
              controller: descriptionController,
              enabled: !isSubmitting,
              maxLines: 4,
              maxLength: 5000,
              decoration: InputDecoration(
                hintText: 'Describe what this proof is showing...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 20),


    SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
        onPressed: isSubmitting ? null : submitProof,
        style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF00966E),
        disabledBackgroundColor: const Color(0xFF9CCFC0),
        shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        ),
    ),
          child: isSubmitting
          ? const SizedBox(
          height: 22,
          width: 22,
          child: CircularProgressIndicator(
          color: Colors.white,
          strokeWidth: 2,
          ),
        )
        : const Text(
          'Submit Proof',
          style: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
          ),
    ),
    ),
    ),


            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
