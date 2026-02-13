import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:period_tracking/models/cycle_log.dart';

// Using colors from home_screen.dart for consistency
const Color neutralGrey50 = Color(0xFFF8FAF9);
const Color neutralGrey800 = Color(0xFF3B403E);
const Color tealNeutral600 = Color(0xFF347474);
const Color sage200 = Color(0xFFCCDCD2);

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cycleBox = Hive.box('cycle_history_box');
    final userId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: neutralGrey50,
      appBar: AppBar(
        title: const Text('Cycle History', style: TextStyle(color: neutralGrey800, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: neutralGrey800),
      ),
      body: ValueListenableBuilder(
        valueListenable: cycleBox.listenable(),
        builder: (context, box, _) {
          if (userId == null) {
            return const Center(child: Text('Not logged in.'));
          }

          final userCycles = box.values.where((log) => log is CycleLog && log.id.startsWith(userId)).cast<CycleLog>().toList();
          userCycles.sort((a, b) => b.startDate.compareTo(a.startDate)); // Sort by most recent first

          if (userCycles.isEmpty) {
            return const Center(
              child: Text(
                'No cycle history found.\nStart by logging your period.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: userCycles.length,
            itemBuilder: (context, index) {
              final cycle = userCycles[index];
              final periodLength = cycle.endDate.difference(cycle.startDate).inDays + 1;

              // Calculate cycle length based on the start of the next cycle
              final int cycleLength = (index > 0)
                  ? cycle.startDate.difference(userCycles[index - 1].startDate).inDays
                  : 0; // No cycle length for the most recent period

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 2,
                shadowColor: sage200.withOpacity(0.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${DateFormat.yMMMMd().format(cycle.startDate)} - ${DateFormat.yMMMMd().format(cycle.endDate)}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: neutralGrey800),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildStat('Period Length', '$periodLength days'),
                          _buildStat('Cycle Length', cycleLength > 0 ? '$cycleLength days' : 'N/A'),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tealNeutral600)),
      ],
    );
  }
}
