import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:period_tracking/models/cycle_log.dart';
import 'package:period_tracking/models/symptom.dart';
import 'package:intl/intl.dart';

// Data class to hold all the calculated insights for the UI
class InsightsDisplayData {
  final String cycleNature;
  final String cycleVariation;
  final int averageCycleLength;
  final List<MonthlyCycleData> cycleHistory;
  /// Data-driven tip for Pattern Recognition (e.g. "You often log Cramps around day 12.") or prompt to log.
  final String patternTip;
  final String patternSubtext;

  InsightsDisplayData({
    required this.cycleNature,
    required this.cycleVariation,
    required this.averageCycleLength,
    required this.cycleHistory,
    required this.patternTip,
    required this.patternSubtext,
  });
}

class MonthlyCycleData {
  final String month;
  final int length;
  final double percentage;

  MonthlyCycleData({required this.month, required this.length, required this.percentage});
}

class InsightsViewModel {
  final String? userId;
  InsightsViewModel({String? overrideUserId}) : userId = overrideUserId ?? FirebaseAuth.instance.currentUser?.uid;

  InsightsDisplayData getInsights() {
    final uid = userId;
    if (uid == null) {
      return InsightsDisplayData(cycleNature: 'No Data', cycleVariation: '', averageCycleLength: 0, cycleHistory: [], patternTip: 'Log in to see insights.', patternSubtext: '');
    }

    final cycleBox = Hive.box('cycle_history_box');
    final symptomBox = Hive.box('symptom_log_box');
    final userCycles = cycleBox.values.whereType<CycleLog>().where((log) => log.id.startsWith(uid)).toList();
    userCycles.sort((a, b) => a.startDate.compareTo(b.startDate));

    if (userCycles.length < 2) {
      return InsightsDisplayData(cycleNature: 'Not Enough Data', cycleVariation: 'Log at least 2 cycles to see insights.', averageCycleLength: 0, cycleHistory: [], patternTip: 'Log at least 2 cycles and symptoms to see patterns.', patternSubtext: 'Use Daily Log to record how you feel.');
    }

    List<int> cycleLengths = [];
    for (int i = 0; i < userCycles.length - 1; i++) {
      cycleLengths.add(userCycles[i + 1].startDate.difference(userCycles[i].startDate).inDays);
    }

    final averageLength = (cycleLengths.reduce((a, b) => a + b) / cycleLengths.length).round();
    final minLength = cycleLengths.reduce(math.min);
    final maxLength = cycleLengths.reduce(math.max);

    final isIrregular = (maxLength - minLength) > 8;

    final cycleNature = isIrregular ? 'Irregular' : 'Regular';
    final cycleVariation = isIrregular ? 'Based on your last ${cycleLengths.length} months of data, your cycle shows significant variation ($minLength to $maxLength days).' : 'Your cycle length is consistent, varying by less than 8 days.';
    
    // Prepare data for the chart (last 6 months)
    List<MonthlyCycleData> history = [];
    final recentCycles = userCycles.length > 6 ? userCycles.sublist(userCycles.length - 6) : userCycles;
    int chartMaxLength = 45; // Set a max for UI representation

    for (var cycle in recentCycles) {
      int length = 30;
      final cycleIndex = userCycles.indexOf(cycle);
      if (cycleIndex < userCycles.length - 1) {
        length = userCycles[cycleIndex + 1].startDate.difference(cycle.startDate).inDays;
      }
      history.add(MonthlyCycleData(
        month: DateFormat('MMM \'yy').format(cycle.startDate),
        length: length,
        percentage: (length / chartMaxLength).clamp(0.0, 1.0),
      ));
    }

    // Pattern Recognition: use symptom data to build a tip (what the info dialog says)
    final userSymptoms = symptomBox.values.whereType<Symptom>().where((s) => s.id.startsWith(uid)).toList();
    String patternTip;
    String patternSubtext;
    if (userSymptoms.isEmpty) {
      patternTip = 'Log symptoms on the Daily Log to see personalized patterns here.';
      patternSubtext = 'Track cramps, mood, energy, and more to get tips like "Cramps often around day 12."';
    } else {
      // For each symptom, find which cycle it falls in and day-of-cycle (1-based)
      final List<MapEntry<String, int>> symptomDays = [];
      for (final s in userSymptoms) {
        final symptomDate = DateTime(s.date.year, s.date.month, s.date.day);
        for (var i = 0; i < userCycles.length; i++) {
          final start = DateTime(userCycles[i].startDate.year, userCycles[i].startDate.month, userCycles[i].startDate.day);
          final end = i < userCycles.length - 1
              ? DateTime(userCycles[i + 1].startDate.year, userCycles[i + 1].startDate.month, userCycles[i + 1].startDate.day).subtract(const Duration(days: 1))
              : start.add(Duration(days: averageLength));
          if (!symptomDate.isBefore(start) && !symptomDate.isAfter(end)) {
            final dayOfCycle = symptomDate.difference(start).inDays + 1;
            symptomDays.add(MapEntry(s.name, dayOfCycle));
            break;
          }
        }
      }
      if (symptomDays.isEmpty) {
        patternTip = 'Your logged symptoms will show patterns once they fall within your cycle dates.';
        patternSubtext = 'Keep logging on Daily Log.';
      } else {
        // Most common symptom
        final byName = <String, List<int>>{};
        for (final e in symptomDays) {
          byName.putIfAbsent(e.key, () => []).add(e.value);
        }
        String topName = '';
        int topCount = 0;
        for (final entry in byName.entries) {
          if (entry.value.length > topCount) {
            topCount = entry.value.length;
            topName = entry.key;
          }
        }
        final days = byName[topName]!;
        final avgDay = (days.reduce((a, b) => a + b) / days.length).round();
        final minD = days.reduce(math.min);
        final maxD = days.reduce(math.max);
        if (minD == maxD) {
          patternTip = 'You often log $topName on day $avgDay of your cycle.';
        } else {
          patternTip = 'You often log $topName around days $minD–$maxD of your cycle.';
        }
        patternSubtext = 'Based on ${symptomDays.length} symptom log${symptomDays.length == 1 ? '' : 's'}. Log more to see more patterns.';
      }
    }

    return InsightsDisplayData(
      cycleNature: cycleNature,
      cycleVariation: cycleVariation,
      averageCycleLength: averageLength,
      cycleHistory: history,
      patternTip: patternTip,
      patternSubtext: patternSubtext,
    );
  }
}
