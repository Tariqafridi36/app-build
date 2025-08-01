import 'dart:convert';
import 'dart:io';
import 'package:mobile/core/constants/constants.dart';
import 'package:flutter/material.dart';
import 'package:mobile/widgets/floating_round_button.dart';
import '../../core/services/account.service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:multi_select_flutter/multi_select_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

class ProfileSettingsModal extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final bool isLoading;

  const ProfileSettingsModal({
    super.key,
    this.userData,
    this.isLoading = false,
  });

  @override
  State<ProfileSettingsModal> createState() => _ProfileSettingsModalState();
}

class _ProfileSettingsModalState extends State<ProfileSettingsModal> {
  Map<String, dynamic>? user;
  bool isLoading = true;
  Map<String, TextEditingController> controllers = {};
  List<File> galleryImages = [];
  List<String> otherImageUrls = [];
  bool isUploading = false;

  @override
  void initState() {
    super.initState();
    user = widget.userData;
    fetchBioData();
  }

  Future<void> fetchBioData() async {
    try {
      if (user != null) {
        final List<dynamic> uploadedData = user!["otherPhotos"];

        final List<String> urls = uploadedData.map((jsonString) {
          final fileData = jsonDecode(jsonString);
          final path = fileData["filePath"];
          return "${ApiConstants.baseUrl.replaceAll("/api/v1", "")}/${path.replaceAll("\\", "/")}";
        }).toList();

        setState(() {
          for (var key in user!.keys) {
            controllers[key] = TextEditingController(
              text: user![key]?.toString() ?? '',
            );
          }
          isLoading = false;
          otherImageUrls = urls;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      print(e);
      setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    for (var controller in controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _buildTextField(String label, String key) {
    controllers.putIfAbsent(
      key,
      () => TextEditingController(text: user?[key]?.toString() ?? ''),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: controllers[key],
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildWeightSlider(String key) {
    double initialValue = double.tryParse(user?[key]?.toString() ?? '') ?? 60.0;

    return StatefulBuilder(
      builder: (context, setState) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Weight",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Slider(
                value: initialValue,
                min: 30,
                max: 200,
                divisions: 170,
                label: "${initialValue.round()} kg",
                onChanged: (value) {
                  setState(() => initialValue = value);
                  controllers.putIfAbsent(key, () => TextEditingController());
                  controllers[key]!.text = value.toStringAsFixed(0);
                },
              ),
              Text(
                "${initialValue.round()} kg",
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildListDataDropdown(
    String key,
    String lable,
    List<String> listData,
  ) {
    controllers.putIfAbsent(
      key,
      () => TextEditingController(text: user?[key]?.toString() ?? ''),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: DropdownSearch<String>(
        items: listData,
        selectedItem: controllers[key]!.text.isEmpty
            ? null
            : controllers[key]!.text,
        onChanged: (value) {
          if (value != null) controllers[key]!.text = value;
        },
        dropdownDecoratorProps: DropDownDecoratorProps(
          dropdownSearchDecoration: InputDecoration(
            labelText: lable,
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
        ),
        popupProps: const PopupProps.menu(
          showSearchBox: true,
          fit: FlexFit.loose,
        ),
      ),
    );
  }

  Widget _buildDropdownField(String label, String key, List<String> options) {
    controllers.putIfAbsent(
      key,
      () => TextEditingController(text: user?[key]?.toString() ?? ''),
    );

    String rawValue = controllers[key]!.text.trim();

    // Try to match ignoring case
    String? matchedValue = options.firstWhere(
      (e) => e.toLowerCase() == rawValue.toLowerCase(),
      orElse: () => '',
    );

    // If matchedValue not found in list, make it null
    String? currentValue = options.contains(matchedValue) ? matchedValue : null;

    // Add default "Select" placeholder option at the top
    final dropdownItems = [
      const DropdownMenuItem<String>(
        value: null,
        child: Text("Select...", style: TextStyle(color: Colors.grey)),
      ),
      ...options.map((val) => DropdownMenuItem(value: val, child: Text(val))),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: DropdownButtonFormField<String>(
        value: currentValue,
        isExpanded: true,
        items: dropdownItems,
        onChanged: (value) {
          controllers[key]!.text = value ?? '';
        },
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildDatePickerField(String label, String key) {
    controllers.putIfAbsent(
      key,
      () => TextEditingController(text: user?[key]?.toString() ?? ''),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: controllers[key],
        readOnly: true,
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onTap: () async {
          final initialDate =
              DateTime.tryParse(controllers[key]!.text) ?? DateTime(2000);
          final picked = await showDatePicker(
            context: context,
            initialDate: initialDate,
            firstDate: DateTime(1900),
            lastDate: DateTime.now(),
          );
          if (picked != null) {
            controllers[key]!.text = picked.toIso8601String().split('T').first;
          }
        },
      ),
    );
  }

  Widget _section({
    required String title,
    required IconData icon,
    required List<Widget> fields,
    required VoidCallback onSave,
  }) {
    return ExpansionTile(
      title: Row(
        children: [
          Icon(icon, color: Colors.black, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      ),
      children: [
        ...fields,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: ElevatedButton.icon(
            onPressed: onSave,
            icon: const Icon(Icons.save),
            label: const Text("Save Changes"),
          ),
        ),
      ],
    );
  }

  Widget _gallerySection({
    required String title,
    required IconData icon,
    required List<File> images,
    required VoidCallback onPickImages,
    required VoidCallback onSaveGallery,
    required void Function(int index) onDeleteImage,
  }) {
    return ExpansionTile(
      title: Row(
        children: [
          Icon(icon, color: Colors.black, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      ),
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (images.isEmpty && otherImageUrls.isEmpty)
                const Text("No images selected.")
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: images.length + otherImageUrls.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemBuilder: (_, index) {
                    final isUrlImage = index < otherImageUrls.length;

                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: isUrlImage
                              ? Image.network(
                                  otherImageUrls[index],
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                )
                              : Image.file(
                                  images[index - otherImageUrls.length],
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                ),
                        ),

                        // Delete Button
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () {
                              if (isUrlImage) {
                                _deleteGalleryPhoto(
                                  context,
                                  otherImageUrls[index],
                                );
                              } else {
                                onDeleteImage(index - otherImageUrls.length);
                              }
                            },
                            child: Container(
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black54,
                              ),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),

              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RoundIconButton(
                    icon: Icons.photo_library,
                    color: Colors.black,
                    onPressed: onPickImages,
                  ),
                  RoundIconButton(
                    icon: Icons.save,
                    color: Colors.black,
                    onPressed: onSaveGallery,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMultiLocationField(
    String label,
    String key,
    List<String> items,
  ) {
    controllers.putIfAbsent(key, () => TextEditingController());

    // Initialize with existing comma-separated string
    final initialValues = controllers[key]!.text.isNotEmpty
        ? controllers[key]!.text.split(',').map((e) => e.trim()).toList()
        : <String>[];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: MultiSelectDialogField<String>(
        items: items.map((e) => MultiSelectItem<String>(e, e)).toList(),
        title: Text(label),
        initialValue: initialValues,
        searchable: true,
        listType: MultiSelectListType.CHIP,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        buttonText: Text(label),
        onConfirm: (values) {
          controllers[key]!.text = values.join(', ');
        },
        chipDisplay: MultiSelectChipDisplay(
          chipColor: Colors.blue.shade50,
          textStyle: const TextStyle(color: Colors.black),
        ),
      ),
    );
  }

  Widget _buildAgeRangeSlider(String key, {int min = 18, int max = 60}) {
    controllers.putIfAbsent(key, () => TextEditingController());

    // Default values
    RangeValues _range = const RangeValues(20, 30);

    // If value exists, parse it from controller
    if (controllers[key]!.text.isNotEmpty &&
        controllers[key]!.text.contains('to')) {
      final parts = controllers[key]!.text
          .split('to')
          .map((e) => int.tryParse(e.trim()))
          .toList();
      if (parts.length == 2 && parts[0] != null && parts[1] != null) {
        _range = RangeValues(parts[0]!.toDouble(), parts[1]!.toDouble());
      }
    }

    return StatefulBuilder(
      builder: (context, setState) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Partner Age Range",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              RangeSlider(
                values: _range,
                min: min.toDouble(),
                max: max.toDouble(),
                divisions: max - min,
                labels: RangeLabels(
                  "${_range.start.round()}",
                  "${_range.end.round()}",
                ),
                onChanged: (RangeValues values) {
                  setState(() => _range = values);
                  controllers[key]!.text =
                      "${values.start.round()} to ${values.end.round()}";
                },
              ),
              Text(
                "${_range.start.round()} to ${_range.end.round()}",
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildIncomeSlider(
    String key, {
    int min = 0,
    int max = 100000,
    int step = 500,
    String currency = "USD",
  }) {
    controllers.putIfAbsent(key, () => TextEditingController());

    double incomeValue = double.tryParse(controllers[key]!.text) ?? 0;

    return StatefulBuilder(
      builder: (context, setState) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Income (${currency})",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Slider(
                value: incomeValue.clamp(min.toDouble(), max.toDouble()),
                min: min.toDouble(),
                max: max.toDouble(),
                divisions: ((max - min) ~/ step),
                label: "$currency ${incomeValue.toInt()}",
                onChanged: (value) {
                  setState(() {
                    incomeValue = value;
                    controllers[key]!.text = incomeValue.toInt().toString();
                  });
                },
              ),
              Text(
                "$currency ${incomeValue.toInt()}",
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSiblingSlider(String key, {int min = 0, int max = 10}) {
    controllers.putIfAbsent(key, () => TextEditingController());

    double value = double.tryParse(controllers[key]!.text) ?? 0;

    return StatefulBuilder(
      builder: (context, setState) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Number of Siblings",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Slider(
                value: value.clamp(min.toDouble(), max.toDouble()),
                min: min.toDouble(),
                max: max.toDouble(),
                divisions: max - min,
                label: value.round().toString(),
                onChanged: (newVal) {
                  setState(() => value = newVal);
                  controllers[key]!.text = value.round().toString();
                },
              ),
              Text(
                "Siblings: ${value.round()}",
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMultiSelectField(
    String label,
    String key,
    List<String> options,
  ) {
    // Set controller value from List or default to empty string
    controllers.putIfAbsent(
      key,
      () => TextEditingController(
        text: (user?[key] is List && (user?[key] as List).isNotEmpty)
            ? (user![key] as List).join(', ')
            : '',
      ),
    );

    // Convert stored comma-separated string to list
    List<String> selectedItems =
        controllers[key]!.text != "[]" && controllers[key]!.text != "{}"
        ? controllers[key]!.text.split(',').map((e) => e.trim()).toList()
        : [];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          MultiSelectDialogField<String>(
            items: options.map((lang) => MultiSelectItem(lang, lang)).toList(),
            title: Text(label),
            searchable: true,
            initialValue: selectedItems,
            buttonText: Text(
              selectedItems.isEmpty ? "Select..." : selectedItems.join(', '),
              style: TextStyle(
                color: selectedItems.isEmpty ? Colors.grey : Colors.black,
              ),
            ),
            onConfirm: (values) {
              controllers[key]!.text = values.join(', ');
            },
            chipDisplay: MultiSelectChipDisplay(
              items: selectedItems
                  .map((e) => MultiSelectItem<String>(e, e))
                  .toList(),
              onTap: (val) {
                selectedItems.remove(val);
                controllers[key]!.text = selectedItems.join(', ');
              },
              chipColor: Colors.blue.shade50,
              textStyle: const TextStyle(color: Colors.black),
            ),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMultilineTextField(
    String label,
    String key, {
    int maxLines = 5,
  }) {
    controllers.putIfAbsent(
      key,
      () => TextEditingController(text: user?[key]?.toString() ?? ''),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextFormField(
        controller: controllers[key],
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: "Write about yourself, your personality, interests, etc.",
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          alignLabelWithHint: true,
        ),
      ),
    );
  }

  Future<void> _saveSection(List<String> keysToSave, String section) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final data = {
        for (var key in keysToSave) key: controllers[key]?.text.trim() ?? '',
      };

      if (section == 'basic') {
        await AccountService.updateBioBasicData(token, data);
      } else if (section == 'partner') {
        await AccountService.updatePartnerPreferenceData(token, data);
      } else if (section == 'education') {
        await AccountService.updateEducationAndCareerData(token, data);
      } else if (section == 'family') {
        await AccountService.updateFamiltyData(token, data);
      } else if (section == 'lifestyle') {
        await AccountService.updateLifeStyleData(token, data);
      }

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Section saved successfully!")),
      );
    } catch (e) {
      Navigator.of(context).pop();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error saving section: $e")));
    }
  }

  Future<void> _pickImages() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['png', 'jpg', 'jpeg'],
      allowMultiple: true,
    );

    if (result != null && result.files.isNotEmpty) {
      setState(() {
        galleryImages.addAll(result.files.map((f) => File(f.path!)));
      });
    }
  }

  Future<void> _saveGallery(BuildContext context) async {
    // Upload galleryImages to your server or save locally

    if (galleryImages.isEmpty) return;

    setState(() => isUploading = true);
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    try {
      final response = await AccountService.uploadGalleryPhotos(
        token: token,
        filePaths: galleryImages.map((f) => f.path).toList(),
      );

      final fullResponse = await http.Response.fromStream(response);
      final responseBody = jsonDecode(fullResponse.body);

      if (response.statusCode == 200 && responseBody['code'] == 200) {
        // Assume responseBody['data'] contains a list of JSON-encoded file objects
        final List<dynamic> uploadedData = responseBody['data'];

        final List<String> urls = uploadedData.map((jsonString) {
          final fileData = jsonDecode(jsonString);
          final path = fileData["filePath"];
          return "${ApiConstants.baseUrl.replaceAll("/api/v1", "")}/${path.replaceAll("\\", "/")}";
        }).toList();

        setState(() {
          otherImageUrls = urls;
          galleryImages.clear();
          isUploading = false;
        });

        _showSnackBar("Images uploaded successfully!", context);
      } else {
        _showSnackBar("Upload failed: ${response.statusCode}", context);
        setState(() => isUploading = false);
      }
    } catch (e) {
      _showSnackBar("Upload error: $e", context);
      setState(() => isUploading = false);
    }
  }

  Future<void> _deleteGalleryPhoto(BuildContext context, String file) async {
    setState(() => isUploading = true);
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    try {
      final response = await AccountService.deleteOtherPhoto(
        token: token,
        filePath: file,
      );
      final responseBody = jsonDecode(response.body);

      if (response.statusCode == 200 && responseBody['code'] == 200) {
        // Assume responseBody['data'] contains a list of JSON-encoded file objects
        final List<dynamic> uploadedData = responseBody['data'];

        final List<String> urls = uploadedData.map((jsonString) {
          final fileData = jsonDecode(jsonString);
          final path = fileData["filePath"];
          return "${ApiConstants.baseUrl.replaceAll("/api/v1", "")}/${path.replaceAll("\\", "/")}";
        }).toList();

        setState(() {
          otherImageUrls = urls;
          galleryImages.clear();
          isUploading = false;
        });

        _showSnackBar("Image deleted successfully!", context);
      } else {
        _showSnackBar("Delete failed: ${response.statusCode}", context);
        setState(() => isUploading = false);
      }
    } catch (e) {
      _showSnackBar("Delete error: $e", context);
      setState(() => isUploading = false);
    }
  }

  Widget _buildHeightSlider(String key) {
    double initialValue =
        double.tryParse(user?[key]?.toString() ?? '') ?? 170.0;

    return StatefulBuilder(
      builder: (context, setState) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Height",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Slider(
                value: initialValue,
                min: 100,
                max: 220,
                divisions: 120,
                label: "${initialValue.round()} cm",
                onChanged: (value) {
                  setState(() => initialValue = value);
                  controllers.putIfAbsent(key, () => TextEditingController());
                  controllers[key]!.text = value.toStringAsFixed(0);
                },
              ),
              Text(
                "${initialValue.round()} cm",
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSnackBar(String message, context) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.95,
      minChildSize: 0.5,
      maxChildSize: 1.0,
      builder: (_, scrollController) {
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: Material(
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.only(top: 10, bottom: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  // ✅ AppBar-like Header
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Expanded(
                          child: Text(
                            "Settings",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),

                  const Divider(height: 1),

                  Expanded(
                    child: widget.isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : ListView(
                            controller: scrollController,
                            padding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            children: [
                              _gallerySection(
                                title: "Gallery",
                                icon: Icons.photo_album,
                                images: galleryImages,
                                onPickImages: () => _pickImages(),
                                onSaveGallery: () => _saveGallery(context),
                                onDeleteImage: (index) {
                                  setState(() => galleryImages.removeAt(index));
                                },
                              ),
                              _section(
                                title: "Basic Info",
                                icon: Icons.info_outline,
                                fields: [
                                  // _buildGenderRadio("gender"),
                                  _buildDatePickerField(
                                    "Date of Birth",
                                    "dateOfBirth",
                                  ),
                                  _buildDropdownField(
                                    "Marital Status",
                                    "maritalStatus",
                                    ["Single", "Married", "Divorced"],
                                  ),
                                  _buildHeightSlider("height"),
                                  _buildWeightSlider("weight"),
                                  _buildListDataDropdown(
                                    "nationality",
                                    "Nationality",
                                    nationalities,
                                  ),
                                  _buildListDataDropdown(
                                    "religion",
                                    "Religion",
                                    religions,
                                  ),
                                  _buildTextField("Sect", "sect"),
                                  _buildTextField("Caste", "caste"),
                                  _buildListDataDropdown(
                                    "country",
                                    "Country",
                                    nationalities,
                                  ),
                                  _buildTextField("City", "city"),
                                ],
                                onSave: () => _saveSection([
                                  "gender",
                                  "height",
                                  "weight",
                                  "maritalStatus",
                                  "religion",
                                  "nationality",
                                  "dateOfBirth",
                                  "city",
                                  "country",
                                  "sect",
                                  "caste",
                                ], 'basic'),
                              ),

                              _section(
                                title: "Partner Preferences",
                                icon: Icons.heart_broken_outlined,
                                fields: [
                                  _buildAgeRangeSlider("partnerAgeRange"),
                                  _buildListDataDropdown(
                                    "partnerReligion",
                                    "Religion",
                                    religions,
                                  ),
                                  _buildTextField("Caste", "partnerCaste"),
                                  _buildListDataDropdown(
                                    "partnerEducation",
                                    "Education",
                                    educationDegrees,
                                  ),
                                  _buildListDataDropdown(
                                    "partnerProfession",
                                    "Profession",
                                    professions,
                                  ),
                                  _buildTextField(
                                    "Preferences",
                                    "partnerPreferences",
                                  ),
                                  _buildMultiLocationField(
                                    "Location",
                                    "partnerLocation",
                                    nationalities,
                                  ),
                                ],
                                onSave: () => _saveSection([
                                  "partnerAgeRange",
                                  "partnerEducation",
                                  "partnerReligion",
                                  "partnerCaste",
                                  "partnerProfession",
                                  "partnerPreferences",
                                  "partnerLocation",
                                ], "partner"),
                              ),

                              _section(
                                title: "Education & Career",
                                icon: Icons.cast_for_education,
                                fields: [
                                  _buildListDataDropdown(
                                    "education",
                                    "Education",
                                    educationDegrees,
                                  ),
                                  _buildListDataDropdown(
                                    "profession",
                                    "Profession",
                                    professions,
                                  ),
                                  _buildTextField("Institution", "institution"),
                                  _buildTextField("Company", "company"),
                                  _buildIncomeSlider("income"),
                                ],
                                onSave: () => _saveSection([
                                  "education",
                                  "profession",
                                  "institution",
                                  "company",
                                  "income",
                                ], "education"),
                              ),

                              _section(
                                title: "Family Info",
                                icon: Icons.people,
                                fields: [
                                  _buildTextField(
                                    "Father's Name",
                                    "fatherName",
                                  ),
                                  _buildListDataDropdown(
                                    "fatherOccupation",
                                    "Father's Occupation",
                                    professions,
                                  ),

                                  _buildTextField(
                                    "Mother's Name",
                                    "motherName",
                                  ),
                                  _buildListDataDropdown(
                                    "motherOccupation",
                                    "Mother's Occupation",
                                    professions,
                                  ),
                                  _buildDropdownField(
                                    "Family Type",
                                    "familyType",
                                    [
                                      "Nuclear",
                                      "Joint",
                                      "Single Parent",
                                      "Other",
                                    ],
                                  ),
                                  _buildDropdownField(
                                    "Family Values",
                                    "familyValues",
                                    [
                                      "Traditional",
                                      "Moderate",
                                      "Liberal",
                                      "Other",
                                    ],
                                  ),
                                  _buildSiblingSlider("siblings"),
                                ],
                                onSave: () => _saveSection([
                                  "fatherName",
                                  "fatherOccupation",
                                  "motherName",
                                  "motherOccupation",
                                  "familyType",
                                  "familyValues",
                                  "siblings",
                                ], "family"),
                              ),

                              _section(
                                title: "Lifestyle",
                                icon: Icons.style,
                                fields: [
                                  _buildDropdownField("Drinking", "drinking", [
                                    "Yes",
                                    "No",
                                    "Occasionally",
                                  ]),
                                  _buildDropdownField("Smoking", "smoking", [
                                    "Yes",
                                    "No",
                                    "Occasionally",
                                  ]),
                                  _buildDropdownField("Diet", "diet", [
                                    "Veg",
                                    "Non-Veg",
                                    "Vegan",
                                  ]),
                                  _buildMultiLocationField(
                                    "Languages",
                                    "languagesSpoken",
                                    languageOptions,
                                  ),
                                  _buildMultiLocationField(
                                    "Hobbies",
                                    "hobbies",
                                    hobbiesList,
                                  ),

                                  _buildMultiLocationField(
                                    "Personality",
                                    "personality",
                                    personalityTraits,
                                  ),
                                  _buildMultilineTextField(
                                    "Self Description",
                                    "selfDescription",
                                  ),
                                ],
                                onSave: () => _saveSection([
                                  "drinking",
                                  "smoking",
                                  "diet",
                                  "languagesSpoken",
                                  "hobbies",
                                  "personality",
                                  "selfDescription",
                                ], "lifestyle"),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
