import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:period_tracking/models/user_health_profile.dart';
import 'package:period_tracking/screens/login_screen.dart';

// Simple data class for the profile screen's display data
class ProfileDisplayData {
  final String userName;
  final String userEmail;
  final int cycleLength;

  ProfileDisplayData({
    required this.userName,
    required this.userEmail,
    required this.cycleLength,
  });
}

class ProfileViewModel {
  final String? userId = FirebaseAuth.instance.currentUser?.uid;
  final String? userEmail = FirebaseAuth.instance.currentUser?.email;

  ProfileDisplayData getDisplayData() {
    if (userId == null) {
      return ProfileDisplayData(userName: 'User', userEmail: 'No Email', cycleLength: 28);
    }

    final profileBox = Hive.box('user_profile_box');
    final name = profileBox.get('${userId}_name', defaultValue: 'User') as String;
    
    final dynamic rawProfile = profileBox.get(userId);
    final userProfile = (rawProfile is UserHealthProfile) ? rawProfile : null;
    final cycleLength = userProfile?.cycleLength ?? 28;

    return ProfileDisplayData(
      userName: name,
      userEmail: userEmail ?? 'No Email',
      cycleLength: cycleLength,
    );
  }

  /// Saves display name and cycle length to Hive. Returns null on success, or an error message.
  Future<String?> saveSettings({required String displayName, required int cycleLength}) async {
    if (userId == null) return 'Not logged in.';
    if (displayName.trim().isEmpty) return 'Enter a name.';
    if (cycleLength < 21 || cycleLength > 45) return 'Cycle length must be between 21 and 45 days.';

    final profileBox = Hive.box('user_profile_box');
    await profileBox.put('${userId}_name', displayName.trim());

    final raw = profileBox.get(userId);
    final existing = raw is UserHealthProfile ? raw : null;
    final updated = UserHealthProfile(
      id: userId!,
      cycleLength: cycleLength,
      periodLength: existing?.periodLength ?? 5,
      cycleType: existing?.cycleType ?? CycleType.regular,
      linkedMemberId: existing?.linkedMemberId,
    );
    await profileBox.put(userId, updated);
    return null;
  }

  static const String _photoPathKeySuffix = '_photo_path';

  /// Returns the local file path of the user's profile photo, or null if none set.
  String? getPhotoPath() {
    if (userId == null) return null;
    final profileBox = Hive.box('user_profile_box');
    final path = profileBox.get('$userId$_photoPathKeySuffix');
    return path is String ? path : null;
  }

  /// Picks an image from [source], saves it to app storage, and stores the path in Hive.
  /// Returns null on success, or an error message.
  Future<String?> pickAndSavePhoto({required ImageSource source}) async {
    if (userId == null) return 'Not logged in.';
    final picker = ImagePicker();
    final XFile? picked = await picker.pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (picked == null) return null; // User cancelled.

    try {
      final dir = await getApplicationDocumentsDirectory();
      final profilePhotosDir = Directory('${dir.path}/profile_photos');
      if (!await profilePhotosDir.exists()) {
        await profilePhotosDir.create(recursive: true);
      }
      final file = File('${profilePhotosDir.path}/$userId.jpg');
      await File(picked.path).copy(file.path);

      final profileBox = Hive.box('user_profile_box');
      await profileBox.put('$userId$_photoPathKeySuffix', file.path);
      return null;
    } catch (e) {
      return 'Could not save photo. Try again.';
    }
  }

  Future<void> logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (Route<dynamic> route) => false,
      );
    }
  }
}
