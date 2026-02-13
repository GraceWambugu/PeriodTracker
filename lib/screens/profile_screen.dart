import 'dart:io';

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:period_tracking/screens/insights_screen.dart';
import 'package:period_tracking/view_models/profile_view_model.dart';

const Color primary = Color(0xFFf472b6);
const Color secondary = Color(0xFFa78bfa);
const Color roseAccent = Color(0xFFfbcfe8);
const Color lavenderAccent = Color(0xFFddd6fe);
const Color backgroundWarm = Color(0xFFfffcf9);
const Color surface = Color(0xFFffffff);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileViewModel _viewModel;
  late ProfileDisplayData _displayData;

  @override
  void initState() {
    super.initState();
    _viewModel = ProfileViewModel();
    _displayData = _viewModel.getDisplayData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundWarm,
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildProfileHeader(_displayData.userName),
            _buildSectionTitle('Cycle Data & Goals'),
            _buildCycleDataCard(_displayData.cycleLength),
            const SizedBox(height: 24),
            _buildSignOutButton(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: backgroundWarm.withOpacity(0.8),
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios, color: primary),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: const Text('Profile', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w800)),
      centerTitle: true,
      actions: const [],
    );
  }

  Widget _buildProfileHeader(String name) {
    return ValueListenableBuilder(
      valueListenable: Hive.box('user_profile_box').listenable(),
      builder: (context, box, _) {
        final path = _viewModel.getPhotoPath();
        final hasPhoto = path != null && path.isNotEmpty && File(path).existsSync();
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomRight,
                children: [
                  GestureDetector(
                    onTap: _showPickPhotoOptions,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(shape: BoxShape.circle, color: roseAccent.withOpacity(0.4)),
                      child: CircleAvatar(
                        radius: 56,
                        backgroundImage: hasPhoto ? FileImage(File(path!)) : null,
                        backgroundColor: hasPhoto ? null : Colors.grey.shade200,
                        child: hasPhoto ? null : const Icon(Icons.person, size: 56, color: primary),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: GestureDetector(
                      onTap: _showPickPhotoOptions,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(shape: BoxShape.circle, color: primary),
                        child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.black87)),
              const SizedBox(height: 4),
              Text(
                'Tap photo to change',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPickPhotoOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Profile photo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.photo_camera, color: primary),
                title: const Text('Take photo'),
                onTap: () async {
                  Navigator.of(context).pop();
                  await _pickAndSave(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: primary),
                title: const Text('Choose from gallery'),
                onTap: () async {
                  Navigator.of(context).pop();
                  await _pickAndSave(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndSave(ImageSource source) async {
    final error = await _viewModel.pickAndSavePhoto(source: source);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red.shade700),
      );
    } else {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile photo updated.'), backgroundColor: primary),
      );
    }
  }

  void _showNotificationsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.notifications_outlined, color: primary, size: 28),
                  const SizedBox(width: 12),
                  const Text('Notifications & tips', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
                ],
              ),
              const SizedBox(height: 16),
              _notificationTile(
                icon: Icons.menu_book_outlined,
                title: 'New things to read',
                subtitle: 'Curated articles on cycle health, nutrition, and wellness.',
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InsightsScreen()));
                },
              ),
              _notificationTile(
                icon: Icons.lightbulb_outline,
                title: 'Tip',
                subtitle: 'Log symptoms on the Daily Log for personalized pattern insights on the Insights tab.',
                onTap: () => Navigator.of(context).pop(),
              ),
              _notificationTile(
                icon: Icons.lightbulb_outline,
                title: 'Tip',
                subtitle: 'Edit your cycle length in Edit Settings if your typical cycle is different from 28 days.',
                onTap: () => Navigator.of(context).pop(),
              ),
              _notificationTile(
                icon: Icons.chat_bubble_outline,
                title: 'Tip',
                subtitle: 'Use the AI Chat to ask questions about your cycle and get supportive answers.',
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _notificationTile({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: roseAccent.withOpacity(0.5), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: primary, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87, fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(color: Colors.grey.shade700, fontSize: 13, height: 1.3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditSettingsDialog() {
    final nameController = TextEditingController(text: _displayData.userName);
    int selectedCycleLength = _displayData.cycleLength;
    const cycleOptions = [21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Edit Settings', style: TextStyle(color: Colors.black87)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Username', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      hintText: 'Your name',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 20),
                  const Text('Cycle length (days)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<int>(
                    value: selectedCycleLength,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                    ),
                    items: cycleOptions.map((d) => DropdownMenuItem(value: d, child: Text('$d days'))).toList(),
                    onChanged: (v) => setDialogState(() => selectedCycleLength = v ?? 28),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
              ElevatedButton(
                onPressed: () async {
                  final err = await _viewModel.saveSettings(displayName: nameController.text, cycleLength: selectedCycleLength);
                  if (!context.mounted) return;
                  if (err != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: Colors.red.shade700));
                    return;
                  }
                  Navigator.of(context).pop();
                  setState(() => _displayData = _viewModel.getDisplayData());
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Settings saved.'), backgroundColor: Color(0xFFf472b6)));
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: primary, foregroundColor: Colors.white),
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.black87)),
      ),
    );
  }

  Widget _buildCycleDataCard(int cycleLength) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.pink.shade50),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)]
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Current Cycle: $cycleLength Days', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 4),
                  Text('Focus: Symptom Tracking', style: TextStyle(fontSize: 14, color: Colors.grey.shade600)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => _showEditSettingsDialog(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: roseAccent.withOpacity(0.4),
                      foregroundColor: primary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Edit Settings', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Container(
              width: 96, height: 96,
              decoration: BoxDecoration(
                color: roseAccent.withOpacity(0.4),
                borderRadius: BorderRadius.circular(20)
              ),
              child: const Icon(Icons.calendar_month, color: primary, size: 48),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildSignOutButton() {
    return TextButton.icon(
      icon: const Icon(Icons.logout, color: Colors.grey),
      label: const Text('Sign Out', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
      onPressed: () => _viewModel.logout(context),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
