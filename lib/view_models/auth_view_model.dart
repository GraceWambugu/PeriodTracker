import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:period_tracking/models/user_health_profile.dart';
import 'package:period_tracking/screens/home_screen.dart';

class AuthViewModel {
  Future<String?> login(String email, String password) async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      return null; // Indicates success
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'An unknown login error occurred.';
    }
  }

  Future<String?> signup(
    String name, String email, String password, String confirmPassword
  ) async {
    if (password != confirmPassword) {
      return 'Passwords do not match.';
    }

    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      if (credential.user != null) {
        final userId = credential.user!.uid;
        final profileBox = Hive.box('user_profile_box');

        // Save user's name
        await profileBox.put('${userId}_name', name.trim());

        // Create and save a default health profile
        final defaultProfile = UserHealthProfile(
          id: userId,
          cycleLength: 28, // Default cycle length
          periodLength: 5,   // Default period length
          cycleType: CycleType.regular,
        );
        await profileBox.put(userId, defaultProfile);
        return null; // Indicates success
      }
      return 'Could not create user account.';
    } on FirebaseAuthException catch (e) {
        // Return the actual error message from Firebase.
        return e.message ?? 'An unknown signup error occurred.';
    }
  }
}
