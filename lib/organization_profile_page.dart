
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OrganizationProfilePage extends StatefulWidget {
  const OrganizationProfilePage({super.key});

  @override
  State<OrganizationProfilePage> createState() =>
      _OrganizationProfilePageState();
}

class _OrganizationProfilePageState
    extends State<OrganizationProfilePage> {
  static const String baseUrl = 'http://192.168.1.201:8000';

  final ImagePicker _picker = ImagePicker();

  final nameController = TextEditingController();
  final typeController = TextEditingController();
  final contactController = TextEditingController();
  final addressController = TextEditingController();
  final descriptionController = TextEditingController();

  Map<String, dynamic>? organization;

  File? selectedProfileImage;
  File? selectedCoverImage;

  bool isLoading = true;
  bool isSaving = false;
  bool isEditing = false;

  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchProfile();
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> fetchProfile() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final token = await getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Session expired. Please log in again.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/organization/profile'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final data = Map<String, dynamic>.from(
          result['organization'],
        );

        if (!mounted) return;

        setState(() {
          organization = data;
          _fillControllers(data);
          isLoading = false;
        });
      } else {
        throw Exception(
          result['message'] ?? 'Unable to retrieve profile.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
        isLoading = false;
      });
    }
  }

  void _fillControllers(Map<String, dynamic> data) {
    nameController.text = data['organization_name']?.toString() ?? '';
    typeController.text = data['organization_type']?.toString() ?? '';
    contactController.text = data['contact_no']?.toString() ?? '';
    addressController.text = data['address']?.toString() ?? '';
    descriptionController.text = data['description']?.toString() ?? '';
  }

  String imageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    return '$baseUrl/storage/$path';
  }

  Future<void> pickImage({required bool isProfile}) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1800,
      );

      if (image == null || !mounted) return;

      setState(() {
        if (isProfile) {
          selectedProfileImage = File(image.path);
        } else {
          selectedCoverImage = File(image.path);
        }
      });
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to select image. Please try again.'),
        ),
      );
    }
  }

  Future<void> saveProfile() async {
    if (nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Organization name is required.'),
        ),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      final token = await getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Session expired. Please log in again.');
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/organization/profile'),
      );

      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      });

      request.fields['organization_name'] =
          nameController.text.trim();
      request.fields['organization_type'] =
          typeController.text.trim();
      request.fields['contact_no'] =
          contactController.text.trim();
      request.fields['address'] =
          addressController.text.trim();
      request.fields['description'] =
          descriptionController.text.trim();

      if (selectedProfileImage != null) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'profile_image',
            selectedProfileImage!.path,
          ),
        );
      }

      if (selectedCoverImage != null) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'cover_image',
            selectedCoverImage!.path,
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(
        streamedResponse,
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (!mounted) return;

        setState(() {
          organization = Map<String, dynamic>.from(
            result['organization'],
          );
          selectedProfileImage = null;
          selectedCoverImage = null;
          isEditing = false;
        });

        _fillControllers(organization!);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Organization profile updated successfully.'),
            backgroundColor: Color(0xFF00966E),
          ),
        );
      } else {
        throw Exception(
          result['message'] ?? 'Unable to update profile.',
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
        setState(() => isSaving = false);
      }
    }
  }

  void cancelEditing() {
    if (organization != null) {
      _fillControllers(organization!);
    }

    setState(() {
      selectedProfileImage = null;
      selectedCoverImage = null;
      isEditing = false;
    });
  }

  Widget buildCoverImage() {
    final coverPath = organization?['cover_image']?.toString() ?? '';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          height: 190,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFE4F5EF),
            borderRadius: BorderRadius.circular(16),
          ),
          child: selectedCoverImage != null
              ? ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              selectedCoverImage!,
              fit: BoxFit.cover,
            ),
          )
              : coverPath.isNotEmpty
              ? ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              imageUrl(coverPath),
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
              const Icon(
                Icons.image_outlined,
                size: 55,
                color: Color(0xFF00966E),
              ),
            ),
          )
              : const Center(
            child: Icon(
              Icons.image_outlined,
              size: 55,
              color: Color(0xFF00966E),
            ),
          ),
        ),
        if (isEditing)
          Positioned(
            right: 12,
            top: 12,
            child: _imageButton(
              label: 'Change Cover',
              onPressed: () => pickImage(isProfile: false),
            ),
          ),
      ],
    );
  }

  Widget buildProfileImage() {
    final profilePath =
        organization?['profile_image']?.toString() ?? '';

    ImageProvider? imageProvider;

    if (selectedProfileImage != null) {
      imageProvider = FileImage(selectedProfileImage!);
    } else if (profilePath.isNotEmpty) {
      imageProvider = NetworkImage(imageUrl(profilePath));
    }

    return Stack(
      children: [
        CircleAvatar(
          radius: 53,
          backgroundColor: const Color(0xFF00966E),
          backgroundImage: imageProvider,
          child: imageProvider == null
              ? const Icon(
            Icons.business,
            color: Colors.white,
            size: 48,
          )
              : null,
          onBackgroundImageError:
          imageProvider is NetworkImage ? (_, __) {} : null,
        ),
        if (isEditing)
          Positioned(
            bottom: 0,
            right: 0,
            child: GestureDetector(
              onTap: () => pickImage(isProfile: true),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFF00966E),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.camera_alt,
                  color: Colors.white,
                  size: 19,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _imageButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: isSaving ? null : onPressed,
      icon: const Icon(Icons.camera_alt, size: 17),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.black54,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
    );
  }

  Widget _detailRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF00966E), size: 22),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isEmpty ? 'Not provided' : value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _inputField(
      String label,
      TextEditingController controller, {
        int maxLines = 1,
        TextInputType? keyboardType,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 7),
          TextField(
            controller: controller,
            enabled: !isSaving,
            maxLines: maxLines,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFE0E7E5),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFE0E7E5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildViewMode() {
    final data = organization!;
    final user = data['user'] is Map
        ? Map<String, dynamic>.from(data['user'])
        : <String, dynamic>{};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildCoverImage(),
        Transform.translate(
          offset: const Offset(0, -48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildProfileImage(),
                const SizedBox(width: 17),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 55),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data['organization_name'] ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF263238),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          data['organization_type'] ?? '',
                          style: const TextStyle(
                            color: Color(0xFF00966E),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
           children: [
              Text(
                'Reg. No: ${data['registration_no'] ?? 'Not provided'}',
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 22),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE1EAE7)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Organization Information',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _detailRow(
                      Icons.email_outlined,
                      'Email Address',
                      user['email']?.toString() ?? '',
                    ),
                    const Divider(height: 1),
                    _detailRow(
                      Icons.phone_outlined,
                      'Contact Number',
                      data['contact_no']?.toString() ?? '',
                    ),
                    const Divider(height: 1),
                    _detailRow(
                      Icons.location_on_outlined,
                      'Address',
                      data['address']?.toString() ?? '',
                    ),
                    const Divider(height: 1),
                    _detailRow(
                      Icons.description_outlined,
                      'Description',
                      data['description']?.toString() ?? '',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () {
                    setState(() => isEditing = true);
                  },
                  icon: const Icon(Icons.edit),
                  label: const Text(
                    'Edit Profile',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00966E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _readOnlyField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 7),
          TextFormField(
            initialValue: value,
            readOnly: true,
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFEAECEF),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildEditMode() {
    final data = organization!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildCoverImage(),
        const SizedBox(height: 14),
        Center(child: buildProfileImage()),
        const SizedBox(height: 25),

        _inputField('Organization Name *', nameController),
        _inputField('Organization Type', typeController),
        _readOnlyField(
          'Registration Number',
          data['registration_no']?.toString() ?? '',
        ),
        _readOnlyField(
          'Email Address',
          data['user']?['email']?.toString() ?? '',
        ),
        _inputField(
          'Contact Number',
          contactController,
          keyboardType: TextInputType.phone,
        ),
        _inputField('Address', addressController),
        _inputField(
          'Description',
          descriptionController,
          maxLines: 4,
        ),

        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: isSaving ? null : cancelEditing,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: isSaving ? null : saveProfile,
                icon: isSaving
                    ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Icon(Icons.check),
                label: Text(isSaving ? 'Saving...' : 'Save Changes'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00966E),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    typeController.dispose();
    contactController.dispose();
    addressController.dispose();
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
        iconTheme: const IconThemeData(color: Colors.black),
        title: Text(
          isEditing ? 'Edit Organization Profile' : 'Organization Profile',
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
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
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: fetchProfile,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      )


          : RefreshIndicator(
        onRefresh: fetchProfile,
        color: const Color(0xFF00966E),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(17),
          child: isEditing

              ? buildEditMode()
              : buildViewMode(),
        ),
      ),
    );
  }
}
