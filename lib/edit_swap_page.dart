import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'main.dart';

class EditSwapPage extends StatefulWidget {
  final String swapId;
  final Map<String, dynamic> swapData;

  const EditSwapPage({
    super.key,
    required this.swapId,
    required this.swapData,
  });

  @override
  State<EditSwapPage> createState() => _EditSwapPageState();
}

class _EditSwapPageState extends State<EditSwapPage> {
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _teachSkillController = TextEditingController();
  final TextEditingController _learnSkillController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  String? _selectedTeachSkill;
  String? _selectedLearnSkill;
  String? _selectedLocation;

  bool _isLoading = false;
  bool _isAvailable = true;

  // Custom skill/location flags
  bool _isCustomTeachSkill = false;
  bool _isCustomLearnSkill = false;
  bool _isCustomLocation = false;

  @override
  void initState() {
    super.initState();
    // Load existing data
    _descriptionController.text = widget.swapData['description'] ?? '';
    _isAvailable = widget.swapData['isAvailable'] ?? true;

    // Check if existing skills/location are in the predefined lists
    final teachSkill = widget.swapData['teachSkill'];
    final learnSkill = widget.swapData['learnSkill'];
    final location = widget.swapData['location'];

    if (AppTheme.availableSkills.contains(teachSkill)) {
      _selectedTeachSkill = teachSkill;
    } else {
      _isCustomTeachSkill = true;
      _teachSkillController.text = teachSkill ?? '';
    }

    if (AppTheme.availableSkills.contains(learnSkill)) {
      _selectedLearnSkill = learnSkill;
    } else {
      _isCustomLearnSkill = true;
      _learnSkillController.text = learnSkill ?? '';
    }

    if (AppTheme.availableLocations.contains(location)) {
      _selectedLocation = location;
    } else {
      _isCustomLocation = true;
      _locationController.text = location ?? '';
    }
  }

  Future<void> _updateSwap() async {
    // Get final values (either from dropdown or custom input)
    final teachSkill = _isCustomTeachSkill
        ? _teachSkillController.text.trim()
        : _selectedTeachSkill;
    final learnSkill = _isCustomLearnSkill
        ? _learnSkillController.text.trim()
        : _selectedLearnSkill;
    final location = _isCustomLocation
        ? _locationController.text.trim()
        : _selectedLocation;

    // Validation
    if (teachSkill == null || teachSkill.isEmpty ||
        learnSkill == null || learnSkill.isEmpty ||
        location == null || location.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all required fields")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      print("📤 Updating swap..."); // DEBUG

      // Update swap posting
      await FirebaseFirestore.instance
          .collection('swaps')
          .doc(widget.swapId)
          .update({
        'teachSkill': teachSkill,
        'learnSkill': learnSkill,
        'location': location,
        'description': _descriptionController.text.trim(),
        'isAvailable': _isAvailable,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print("✅ Swap updated successfully!"); // DEBUG

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Swap updated successfully!")),
        );
        Navigator.pop(context); // Go back to previous page
      }
    } catch (e) {
      print("❌ Error updating swap: $e"); // DEBUG
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error updating swap: $e")),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _teachSkillController.dispose();
    _learnSkillController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Swap"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            const Center(
              child: Icon(
                Icons.edit_rounded,
                size: 70,
                color: AppTheme.secondaryAccent,
              ),
            ),
            const SizedBox(height: 20),
            const Center(
              child: Text(
                "Update Your Swap",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryDark,
                ),
              ),
            ),
            const SizedBox(height: 30),

            // Skill to Teach
            const Text(
              "Skill I Can Teach *",
              style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.darkText),
            ),
            const SizedBox(height: 8),
            if (!_isCustomTeachSkill)
              Column(
                children: [
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      hintText: "Select skill to teach",
                      prefixIcon: Icon(Icons.school, color: AppTheme.subtleLight),
                    ),
                    value: _selectedTeachSkill,
                    isExpanded: true,
                    items: [
                      ...AppTheme.availableSkills.map((String value) {
                        return DropdownMenuItem<String>(value: value, child: Text(value));
                      }),
                      const DropdownMenuItem<String>(
                        value: 'custom',
                        child: Text('➕ Enter custom skill', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == 'custom') {
                        setState(() {
                          _isCustomTeachSkill = true;
                          _selectedTeachSkill = null;
                        });
                      } else {
                        setState(() => _selectedTeachSkill = value);
                      }
                    },
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _teachSkillController,
                      decoration: const InputDecoration(
                        hintText: "Type your skill",
                        prefixIcon: Icon(Icons.school, color: AppTheme.subtleLight),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () {
                      setState(() {
                        _isCustomTeachSkill = false;
                        _teachSkillController.clear();
                      });
                    },
                    tooltip: "Use dropdown instead",
                  ),
                ],
              ),
            const SizedBox(height: 20),

            // Skill to Learn
            const Text(
              "Skill I Want to Learn *",
              style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.darkText),
            ),
            const SizedBox(height: 8),
            if (!_isCustomLearnSkill)
              Column(
                children: [
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      hintText: "Select skill to learn",
                      prefixIcon: Icon(Icons.lightbulb, color: AppTheme.subtleLight),
                    ),
                    value: _selectedLearnSkill,
                    isExpanded: true,
                    items: [
                      ...AppTheme.availableSkills.map((String value) {
                        return DropdownMenuItem<String>(value: value, child: Text(value));
                      }),
                      const DropdownMenuItem<String>(
                        value: 'custom',
                        child: Text('➕ Enter custom skill', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == 'custom') {
                        setState(() {
                          _isCustomLearnSkill = true;
                          _selectedLearnSkill = null;
                        });
                      } else {
                        setState(() => _selectedLearnSkill = value);
                      }
                    },
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _learnSkillController,
                      decoration: const InputDecoration(
                        hintText: "Type your skill",
                        prefixIcon: Icon(Icons.lightbulb, color: AppTheme.subtleLight),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () {
                      setState(() {
                        _isCustomLearnSkill = false;
                        _learnSkillController.clear();
                      });
                    },
                    tooltip: "Use dropdown instead",
                  ),
                ],
              ),
            const SizedBox(height: 20),

            // Location
            const Text(
              "Location *",
              style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.darkText),
            ),
            const SizedBox(height: 8),
            if (!_isCustomLocation)
              Column(
                children: [
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      hintText: "Select your location",
                      prefixIcon: Icon(Icons.location_on, color: AppTheme.subtleLight),
                    ),
                    value: _selectedLocation,
                    isExpanded: true,
                    items: [
                      ...AppTheme.availableLocations.map((String value) {
                        return DropdownMenuItem<String>(value: value, child: Text(value));
                      }),
                      const DropdownMenuItem<String>(
                        value: 'custom',
                        child: Text('➕ Enter custom location', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == 'custom') {
                        setState(() {
                          _isCustomLocation = true;
                          _selectedLocation = null;
                        });
                      } else {
                        setState(() => _selectedLocation = value);
                      }
                    },
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        hintText: "Type your location",
                        prefixIcon: Icon(Icons.location_on, color: AppTheme.subtleLight),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () {
                      setState(() {
                        _isCustomLocation = false;
                        _locationController.clear();
                      });
                    },
                    tooltip: "Use dropdown instead",
                  ),
                ],
              ),
            const SizedBox(height: 20),

            // Description
            const Text(
              "Description (Optional)",
              style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.darkText),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: "Tell others more about your swap offer...\ne.g., availability, experience level, etc.",
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 60),
                  child: Icon(Icons.description, color: AppTheme.subtleLight),
                ),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 20),

            // Availability Toggle
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: SwitchListTile(
                title: const Text(
                  "Available for Swap",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  _isAvailable
                      ? "Others can contact you"
                      : "Your swap will be hidden",
                  style: const TextStyle(fontSize: 14),
                ),
                value: _isAvailable,
                activeColor: AppTheme.highlightViolet,
                onChanged: (value) {
                  setState(() => _isAvailable = value);
                },
              ),
            ),
            const SizedBox(height: 40),

            // Update Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _updateSwap,
                icon: _isLoading
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.pureWhite,
                  ),
                )
                    : const Icon(Icons.check_rounded),
                label: Text(_isLoading ? "Updating..." : "Update Swap"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.secondaryAccent,
                  foregroundColor: AppTheme.pureWhite,
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Cancel Button
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}