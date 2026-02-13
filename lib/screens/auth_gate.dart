import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:period_tracking/models/user_health_profile.dart';
import 'package:period_tracking/screens/home_screen.dart';
import 'package:period_tracking/screens/login_screen.dart';
import 'package:period_tracking/screens/partner_dashboard_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const LoginScreen();
        }

        return FutureBuilder(
          future: _isPartner(snapshot.data!.uid),
          builder: (context, partnerSnapshot) {
            if (partnerSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            
            if (partnerSnapshot.data == true) {
              return const PartnerDashboardScreen();
            } else {
              return const HomeScreen();
            }
          },
        );
      },
    );
  }

  // Helper function to determine if the user is a linked partner
  Future<bool> _isPartner(String userId) async {
    final profileBox = Hive.box('user_profile_box');
    final profile = profileBox.get(userId) as UserHealthProfile?;
    // A user is a partner if their profile exists and they are linked to a member.
    return profile?.linkedMemberId != null;
  }
}
