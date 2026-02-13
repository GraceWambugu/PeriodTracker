import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:period_tracking/models/cycle_log.dart';
import 'package:period_tracking/models/symptom.dart';
import 'package:period_tracking/models/user_health_profile.dart';

class DailyLogViewModel {
  final String? userId = FirebaseAuth.instance.currentUser?.uid;

  void loadDataForDate(DateTime date, Function(String?, List<String>, bool) onDataLoaded) {
    if (userId == null) return;

    final cycleBox = Hive.box('cycle_history_box');
    final symptomBox = Hive.box('symptom_log_box');
    final dayOnly = DateUtils.dateOnly(date);

    String? flow;
    bool noPeriod = true;

    final cycleLogs = cycleBox.values.whereType<CycleLog>().where((log) => log.id.startsWith(userId!));
    for (var log in cycleLogs) {
      final logStart = DateUtils.dateOnly(log.startDate);
      final logEnd = DateUtils.dateOnly(log.endDate);
      if (!dayOnly.isBefore(logStart) && !dayOnly.isAfter(logEnd)) {
        flow = log.flowIntensity.toString().split('.').last;
        noPeriod = false;
        break;
      }
    }

    final symptoms = symptomBox.values
        .whereType<Symptom>()
        .where((s) => s.id.startsWith(userId!) && DateUtils.isSameDay(s.date, dayOnly))
        .map((s) => s.name)
        .toList();

    onDataLoaded(flow, symptoms, noPeriod);
  }

  Future<String> saveLog(DateTime date, bool noPeriod, String? selectedFlow, Set<String> selectedSymptoms) async {
    if (userId == null) return 'You must be logged in to save data.';

    final cycleBox = Hive.box('cycle_history_box');
    final symptomBox = Hive.box('symptom_log_box');
    final dayOnly = DateUtils.dateOnly(date);

    // 1. Save Symptoms
    final datePrefix = '$userId-${dayOnly.year}-${dayOnly.month}-${dayOnly.day}';
    final symptomKeysToDelete = symptomBox.keys.where((key) => key.toString().startsWith(datePrefix)).toList();
    await symptomBox.deleteAll(symptomKeysToDelete);

    for (String symptomName in selectedSymptoms) {
      final symptomId = '$datePrefix-$symptomName';
      final symptom = Symptom(id: symptomId, date: dayOnly, name: symptomName, intensity: SymptomIntensity.moderate);
      await symptomBox.put(symptom.id, symptom);
    }

    // 2. Save Cycle/Flow: use date-only for all comparisons and stored values
    final userCycles = cycleBox.values.whereType<CycleLog>().where((log) => log.id.startsWith(userId!)).toList();
    userCycles.sort((a, b) => a.startDate.compareTo(b.startDate));

    CycleLog? existingCycleForDate;
    for (final c in userCycles) {
      final cStart = DateUtils.dateOnly(c.startDate);
      final cEnd = DateUtils.dateOnly(c.endDate);
      if (!dayOnly.isBefore(cStart) && !dayOnly.isAfter(cEnd)) {
        existingCycleForDate = c;
        break;
      }
    }

    if (noPeriod) {
      if (existingCycleForDate != null && DateUtils.isSameDay(dayOnly, existingCycleForDate.startDate)) {
        await cycleBox.delete(existingCycleForDate.id);
      }
    } else if (selectedFlow != null) {
      final flow = FlowIntensity.values.firstWhere((e) => e.toString().endsWith(selectedFlow), orElse: () => FlowIntensity.light);

      // Case 1: This day is the day after an existing cycle's end → extend that cycle
      CycleLog? cycleToExtend;
      for (final c in userCycles) {
        final cEnd = DateUtils.dateOnly(c.endDate);
        if (dayOnly.difference(cEnd).inDays == 1) {
          cycleToExtend = c;
          break;
        }
      }
      if (cycleToExtend != null) {
        cycleToExtend.endDate = dayOnly;
        if (flow.index > cycleToExtend.flowIntensity.index) {
          cycleToExtend.flowIntensity = flow;
        }
        await cycleToExtend.save();
      } else if (existingCycleForDate == null) {
        // Case 2: New period day → create new cycle (date-only for start/end)
        final newCycleId = '$userId-${dayOnly.year}-${dayOnly.month}-${dayOnly.day}';
        final newCycle = CycleLog(id: newCycleId, startDate: dayOnly, endDate: dayOnly, flowIntensity: flow);
        await cycleBox.put(newCycleId, newCycle);
      } else {
        // Case 3: Day already in a cycle → update flow if heavier
        if (flow.index > existingCycleForDate.flowIntensity.index) {
          existingCycleForDate.flowIntensity = flow;
          await existingCycleForDate.save();
        }
      }
    }

    return 'Log saved!';
  }

  /// Log a past period start date. Creates a cycle from [startDate] for [periodLength] days.
  /// Predictions (home, partner dashboard) use all cycles, so they will reflect this.
  Future<String> savePastPeriodStart(DateTime startDate) async {
    if (userId == null) return 'You must be logged in to save data.';
    final cycleBox = Hive.box('cycle_history_box');
    final profileBox = Hive.box('user_profile_box');
    final profile = profileBox.get(userId) as UserHealthProfile?;
    final periodLength = profile?.periodLength ?? 5;
    final start = DateUtils.dateOnly(startDate);
    final end = start.add(Duration(days: periodLength - 1));

    final userCycles = cycleBox.values.whereType<CycleLog>().where((log) => log.id.startsWith(userId!)).toList();
    for (var c in userCycles) {
      final cStart = DateUtils.dateOnly(c.startDate);
      final cEnd = DateUtils.dateOnly(c.endDate);
      if (!start.isAfter(cEnd) && !end.isBefore(cStart)) {
        return 'This period overlaps with an existing log. Edit or delete that log first.';
      }
    }

    final newCycleId = '$userId-${start.year}-${start.month}-${start.day}';
    final newCycle = CycleLog(id: newCycleId, startDate: start, endDate: end, flowIntensity: FlowIntensity.medium);
    await cycleBox.put(newCycleId, newCycle);
    return 'Period logged: ${start.day}/${start.month}/${start.year} for $periodLength days.';
  }
}

extension FirstWhereOrNull<E> on Iterable<E> {
  E? firstWhereOrNull(bool Function(E) test) {
    for (E element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}
