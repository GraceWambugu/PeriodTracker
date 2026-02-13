import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive/hive.dart';
import 'package:period_tracking/models/cycle_log.dart';
import 'package:period_tracking/models/user_health_profile.dart';

// This is the same data structure as the main home screen,
// but it will be populated with the MEMBER's data.
class PartnerDisplayData {
  final String memberId;
  final String memberName;
  final int currentDay;
  final String cyclePhase;
  final int daysUntilNextPeriod;
  final double nextPeriodProgress;
  final int cycleLength;
  final String partnerInsight;

  PartnerDisplayData({
    required this.memberId,
    required this.memberName,
    required this.currentDay,
    required this.cyclePhase,
    required this.daysUntilNextPeriod,
    required this.nextPeriodProgress,
    required this.cycleLength,
    required this.partnerInsight,
  });
}

class PartnerDashboardViewModel {
  final String? partnerId = FirebaseAuth.instance.currentUser?.uid;

  Future<PartnerDisplayData?> getDisplayData() async {
    if (partnerId == null) return null;

    final profileBox = Hive.box('user_profile_box');
    final partnerProfile = profileBox.get(partnerId) as UserHealthProfile?;

    final String? memberId = partnerProfile?.linkedMemberId;
    if (memberId == null) return null; // Not linked to anyone

    // Now, fetch the MEMBER's data using their ID
    final memberProfile = profileBox.get(memberId) as UserHealthProfile? ?? UserHealthProfile(id: memberId);
    
    // We also need the member's real name from Firebase Auth
    // This is a simplification; in a real app, you'd fetch this from a 'users' collection in Firestore.
    final memberName = "Member"; // Placeholder name

    final cycleBox = Hive.box('cycle_history_box');
    final memberCycles = cycleBox.values.whereType<CycleLog>().where((log) => log.id.startsWith(memberId)).toList();
    memberCycles.sort((a, b) => b.startDate.compareTo(a.startDate)); // most recent first (same as HomeViewModel)

    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

    int currentDay = 1;
    if (memberCycles.isNotEmpty) {
      // Use same logic as HomeViewModel: cycle containing today, or most recent cycle
      CycleLog? cycleContainingToday;
      for (final c in memberCycles) {
        final start = DateTime(c.startDate.year, c.startDate.month, c.startDate.day);
        final end = DateTime(c.endDate.year, c.endDate.month, c.endDate.day);
        if (!today.isBefore(start) && !today.isAfter(end)) {
          cycleContainingToday = c;
          break;
        }
      }
      final cycleToUse = cycleContainingToday ?? memberCycles.first;
      final start = DateTime(cycleToUse.startDate.year, cycleToUse.startDate.month, cycleToUse.startDate.day);
      final daysSinceStart = today.difference(start).inDays + 1;
      // Cap at cycle length so partner sees same day as member (e.g. "Day 28" not "Day 35")
      currentDay = daysSinceStart <= memberProfile.cycleLength ? daysSinceStart : memberProfile.cycleLength;
    }

    String cyclePhase = _getCyclePhase(currentDay, memberProfile.cycleLength);
    int daysUntilNextPeriod = memberProfile.cycleLength - currentDay;
    if (daysUntilNextPeriod < 0) daysUntilNextPeriod = 0;

    double nextPeriodProgress = currentDay / memberProfile.cycleLength;
    if (nextPeriodProgress > 1.0) nextPeriodProgress = 1.0;

    String insight = _getPartnerInsight(cyclePhase);

    return PartnerDisplayData(
      memberId: memberId,
      memberName: memberName,
      currentDay: currentDay,
      cyclePhase: cyclePhase,
      daysUntilNextPeriod: daysUntilNextPeriod,
      nextPeriodProgress: nextPeriodProgress,
      cycleLength: memberProfile.cycleLength,
      partnerInsight: insight,
    );
  }

  String _getCyclePhase(int currentDay, int cycleLength) {
    if (currentDay <= 5) return 'Menstrual Phase';
    if (currentDay <= 13) return 'Follicular Phase';
    if (currentDay <= 16) return 'Ovulation Phase';
    return 'Luteal Phase';
  }

  String _getPartnerInsight(String cyclePhase) {
    switch (cyclePhase) {
      case 'Menstrual Phase':
        return 'Your partner may be feeling tired or experiencing cramps. Offer comfort, a warm blanket, or help with chores.';
      case 'Follicular Phase':
        return 'Energy levels are rising. This is a great time to plan fun, active dates or tackle a project together.';
      case 'Ovulation Phase':
        return 'Your partner might feel more social and confident. It\'s a good time for social events or romantic evenings.';
      case 'Luteal Phase':
        return 'Your partner might experience PMS symptoms like mood swings or irritability. Be extra patient, understanding, and supportive.';
      default:
        return 'Log your cycle to get personalized insights.';
    }
  }
}
