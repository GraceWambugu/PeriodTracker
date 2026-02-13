import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive/hive.dart';
import 'package:period_tracking/models/cycle_log.dart';
import 'package:period_tracking/models/user_health_profile.dart';
import 'dart:math' as math;

enum ConceptionChance { low, medium, high }

class HomeDisplayData {
  final String userName;
  final String firstName;
  final int currentDay;
  final String cyclePhase;
  final int daysUntilNextPeriod;
  final double nextPeriodProgress;
  final int cycleLength;
  final ConceptionChance conceptionChance;
  final String conceptionChanceDescription;
  final String healthInsight;
  final int daysUntilOvulation;
  final String ovulationSubtitle;

  HomeDisplayData({
    required this.userName,
    required this.firstName,
    required this.currentDay,
    required this.cyclePhase,
    required this.daysUntilNextPeriod,
    required this.nextPeriodProgress,
    required this.cycleLength,
    required this.conceptionChance,
    required this.conceptionChanceDescription,
    required this.healthInsight,
    required this.daysUntilOvulation,
    required this.ovulationSubtitle,
  });
}

class HomeViewModel {
  final String? userId = FirebaseAuth.instance.currentUser?.uid;

  HomeDisplayData getDisplayData() {
    if (userId == null) {
      return HomeDisplayData(userName: 'Guest', firstName: 'Guest', currentDay: 1, cyclePhase: 'Unknown', daysUntilNextPeriod: 0, nextPeriodProgress: 0, cycleLength: 28, conceptionChance: ConceptionChance.low, conceptionChanceDescription: 'Log your period to see conception chances based on your cycle.', healthInsight: 'Log your cycle to get personalized insights.', daysUntilOvulation: 0, ovulationSubtitle: 'Log your cycle to see');
    }

    final cycleBox = Hive.box('cycle_history_box');
    final profileBox = Hive.box('user_profile_box');
    final profile = profileBox.get(userId) as UserHealthProfile? ?? UserHealthProfile(id: userId!, cycleLength: 28, periodLength: 5, cycleType: CycleType.regular);

    final userCycles = cycleBox.values.whereType<CycleLog>().where((log) => log.id.startsWith(userId!)).toList();
    userCycles.sort((a, b) => b.startDate.compareTo(a.startDate)); // most recent first

    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

    int currentDay = 1;
    if (userCycles.isNotEmpty) {
      CycleLog? cycleContainingToday;
      for (final c in userCycles) {
        final start = DateTime(c.startDate.year, c.startDate.month, c.startDate.day);
        final end = DateTime(c.endDate.year, c.endDate.month, c.endDate.day);
        if (!today.isBefore(start) && !today.isAfter(end)) {
          cycleContainingToday = c;
          break;
        }
      }
      final cycleToUse = cycleContainingToday ?? userCycles.first;
      final start = DateTime(cycleToUse.startDate.year, cycleToUse.startDate.month, cycleToUse.startDate.day);
      final daysSinceStart = today.difference(start).inDays + 1;
      // Cap at cycle length so we never show "Day 43 of 26" — past due = show "Day 26" and "Period in 0 days"
      currentDay = daysSinceStart <= profile.cycleLength ? daysSinceStart : profile.cycleLength;
    }

    String cyclePhase = _getCyclePhase(currentDay, profile.cycleLength);
    int daysUntilNextPeriod = profile.cycleLength - currentDay;
    if (daysUntilNextPeriod < 0) daysUntilNextPeriod = 0;

    double nextPeriodProgress = currentDay / profile.cycleLength;
    if (nextPeriodProgress > 1.0) nextPeriodProgress = 1.0;

    ConceptionChance chance = _getConceptionChance(currentDay, profile.cycleLength);
    String chanceDescription = _getConceptionChanceDescription(currentDay, profile.cycleLength, chance);
    String insight = _getHealthInsight(cyclePhase);

    int ovulationDay = (profile.cycleLength - 14).clamp(8, math.max(8, profile.cycleLength - 10));
    int daysUntilOvulation = ovulationDay - currentDay;
    String ovulationSubtitle = _getOvulationSubtitle(chance, daysUntilOvulation);

    final user = FirebaseAuth.instance.currentUser;
    final fullName = user?.displayName?.trim() ?? '';
    final firstName = _getFirstName(fullName, user?.email);

    return HomeDisplayData(
      userName: fullName.isEmpty ? (user?.email ?? '') : fullName,
      firstName: firstName,
      currentDay: currentDay,
      cyclePhase: cyclePhase,
      daysUntilNextPeriod: daysUntilNextPeriod,
      nextPeriodProgress: nextPeriodProgress,
      cycleLength: profile.cycleLength,
      conceptionChance: chance,
      conceptionChanceDescription: chanceDescription,
      healthInsight: insight,
      daysUntilOvulation: daysUntilOvulation,
      ovulationSubtitle: ovulationSubtitle,
    );
  }

  String _getOvulationSubtitle(ConceptionChance chance, int daysUntilOvulation) {
    if (chance == ConceptionChance.high) return 'High fertility window';
    if (daysUntilOvulation > 0) return 'In $daysUntilOvulation ${daysUntilOvulation == 1 ? 'day' : 'days'}';
    if (daysUntilOvulation == 0) return 'Around ovulation today';
    return 'Low chance';
  }

  String _getFirstName(String displayName, String? email) {
    if (displayName.isNotEmpty) {
      final first = displayName.split(RegExp(r'\s+')).first;
      return first.isEmpty ? 'there' : '${first[0].toUpperCase()}${first.substring(1).toLowerCase()}';
    }
    if (email != null && email.isNotEmpty) {
      final local = email.split('@').first.trim();
      if (local.isEmpty) return 'there';
      final segment = local.split(RegExp(r'[._]')).first;
      if (segment.isEmpty) return 'there';
      return '${segment[0].toUpperCase()}${segment.substring(1).toLowerCase()}';
    }
    return 'there';
  }

  String _getCyclePhase(int currentDay, int cycleLength) {
    if (currentDay <= 5) return 'Menstrual Phase';
    if (currentDay <= 13) return 'Follicular Phase';
    if (currentDay <= 16) return 'Ovulation Phase';
    return 'Luteal Phase';
  }

  ConceptionChance _getConceptionChance(int currentDay, int cycleLength) {
    // Ovulation typically occurs 14 days before the next period
    int ovulationDay = (cycleLength - 14).clamp(8, math.max(8, cycleLength - 10));
    int startFertileWindow = ovulationDay - 5; // 5 days before + ovulation = 6-day window
    int endFertileWindow = ovulationDay;

    if (currentDay >= startFertileWindow && currentDay <= endFertileWindow) {
      return ConceptionChance.high;
    }
    // Approaching fertile window or just after
    if (currentDay >= startFertileWindow - 2 && currentDay < startFertileWindow) {
      return ConceptionChance.medium;
    }
    if (currentDay > endFertileWindow && currentDay <= endFertileWindow + 2) {
      return ConceptionChance.medium;
    }
    return ConceptionChance.low;
  }

  String _getConceptionChanceDescription(int currentDay, int cycleLength, ConceptionChance chance) {
    int ovulationDay = (cycleLength - 14).clamp(8, math.max(8, cycleLength - 10));
    switch (chance) {
      case ConceptionChance.high:
        return 'You\'re in your fertile window (around ovulation). Pregnancy chance is highest.';
      case ConceptionChance.medium:
        if (currentDay < ovulationDay) {
          return 'Chances are rising as you approach ovulation (around day $ovulationDay).';
        }
        return 'Just past ovulation. Chance is declining.';
      case ConceptionChance.low:
        if (currentDay <= 5) return 'Low chance during your period.';
        if (currentDay > ovulationDay + 2) return 'Low chance in luteal phase until your next cycle.';
        return 'Low chance; fertile window is around day ${ovulationDay - 5}–$ovulationDay.';
    }
  }

  String _getHealthInsight(String cyclePhase) {
    switch (cyclePhase) {
      case 'Menstrual Phase':
        return 'Your body is resetting. Prioritize rest and gentle movements. Listen to what your body needs.';
      case 'Follicular Phase':
        return 'Your estrogen is rising. It\'s a great time for high-intensity workouts and creative projects.';
      case 'Ovulation Phase':
        return 'You may feel a peak in energy and social drive. Your fertility is at its highest point.';
      case 'Luteal Phase':
        return 'Progesterone is rising. You might feel more introverted. Focus on strength training and mindful activities.';
      default:
        return 'Log your cycle to get personalized health insights.';
    }
  }
}
