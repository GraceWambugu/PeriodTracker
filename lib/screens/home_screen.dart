import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:period_tracking/models/cycle_log.dart';
import 'package:period_tracking/models/symptom.dart';
import 'package:period_tracking/screens/ai_assistant_screen.dart';
import 'package:period_tracking/screens/daily_log_screen.dart';
import 'package:period_tracking/screens/history_screen.dart';
import 'package:period_tracking/screens/insights_screen.dart';
import 'package:period_tracking/screens/member_sharing_screen.dart';
import 'package:period_tracking/screens/profile_screen.dart';
import 'package:period_tracking/view_models/home_view_model.dart';
import 'dart:math' as math;

const Color primary = Color(0xFFE11D48);
const Color roseSoft = Color(0xFFFDA4AF);
const Color blush = Color(0xFFFFF1F2);
const Color blushMedium = Color(0xFFFFE4E6);
const Color berryDark = Color(0xFF881337);
const Color backgroundLight = Color(0xFFFFF9F9);
const Color accentRose = Color(0xFFFB7185);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  void _navigateTo(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (context) => screen));
  }

  String _greeting(String firstName) {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning, $firstName';
    if (hour < 17) return 'Good afternoon, $firstName';
    return 'Good evening, $firstName';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      body: ListenableBuilder(
        listenable: Listenable.merge([
          Hive.box('cycle_history_box').listenable(),
          Hive.box('symptom_log_box').listenable(),
        ]),
        builder: (context, _) {
          final viewModel = HomeViewModel();
          final displayData = viewModel.getDisplayData();
          final cycleBox = Hive.box('cycle_history_box');

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                backgroundColor: backgroundLight.withOpacity(0.8),
                pinned: true,
                floating: true,
                elevation: 0,
                title: _buildHeader(displayData),
                automaticallyImplyLeading: false,
                toolbarHeight: 70,
              ),
              SliverList(
                delegate: SliverChildListDelegate(
                  [
                    _buildCycleSection(displayData),
                    const SizedBox(height: 24),
                    _buildHealthInsightSection(displayData),
                    const SizedBox(height: 24),
                    _buildPartnerViewCard(),
                    const SizedBox(height: 24),
                    _buildKeyMetricsSection(displayData),
                    const SizedBox(height: 24),
                    _buildMonthCalendar(cycleBox),
                    const SizedBox(height: 24),
                    _buildTodaysLogsSection(),
                    const SizedBox(height: 120),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildPartnerViewCard() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return const SizedBox.shrink();

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('partner_dashboard_views')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.data() == null) return const SizedBox.shrink();
        final data = snapshot.data!.data() as Map<String, dynamic>?;
        final lastViewedAt = data?['lastViewedAt'] as Timestamp?;
        if (lastViewedAt == null) return const SizedBox.shrink();

        final viewedAt = lastViewedAt.toDate();
        final now = DateTime.now();
        final diff = now.difference(viewedAt);
        final isViewingNow = diff.inMinutes < 2;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: blush,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: roseSoft.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(
                  isViewingNow ? Icons.visibility : Icons.visibility_outlined,
                  color: primary,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isViewingNow
                            ? 'Your partner is viewing your dashboard now'
                            : 'Your partner viewed your dashboard',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: berryDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isViewingNow
                            ? 'Right now'
                            : 'Last viewed ${DateFormat.MMMd().format(viewedAt)} at ${DateFormat.jm().format(viewedAt)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(HomeDisplayData displayData) {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    return Row(
      children: [
        GestureDetector(
          onTap: () => _navigateTo(const ProfileScreen()),
          child: ValueListenableBuilder(
            valueListenable: Hive.box('user_profile_box').listenable(),
            builder: (context, box, _) {
              final path = userId != null ? box.get('${userId}_photo_path') : null;
              final hasPhoto = path is String && path.isNotEmpty && File(path).existsSync();
              return CircleAvatar(
                radius: 20,
                backgroundColor: blushMedium,
                backgroundImage: hasPhoto ? FileImage(File(path as String)) : null,
                child: hasPhoto ? null : const Icon(Icons.person, color: accentRose),
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_greeting(displayData.firstName), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
          ],
        ),
        const Spacer(),
      ],
    );
  }

  Widget _buildCycleSection(HomeDisplayData displayData) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24.0),
      child: Column(
        children: [
          _buildCycleRing(displayData),
          const SizedBox(height: 24),
          _buildConceptionChanceCard(displayData.conceptionChance, displayData.conceptionChanceDescription),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _navigateTo(const DailyLogScreen()),
            icon: const Icon(Icons.add, size: 20),
            label: const Text('Log Today'),
            style: ElevatedButton.styleFrom(
              backgroundColor: berryDark,foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
          const SizedBox(height: 24),
          _buildCycleProgressCard(displayData),
        ],
      ),
    );
  }

  Widget _buildCycleRing(HomeDisplayData displayData) {
    return Container(
      width: 256, height: 256,
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: blushMedium, width: 12)),
          ),
          SizedBox(
            width: 256, height: 256,
            child: Transform.rotate(
              angle: math.pi / 4,
              child: CircularProgressIndicator(
                value: displayData.nextPeriodProgress, 
                strokeWidth: 12, 
                color: accentRose,
                backgroundColor: Colors.transparent,
              ),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('DAY', style: TextStyle(color: accentRose, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 2.0)),
              Text('${displayData.currentDay}', style: const TextStyle(fontSize: 60, fontWeight: FontWeight.w800, color: Colors.black87, height: 1.1)),
              Text(displayData.cyclePhase, style: const TextStyle(color: primary, fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConceptionChanceCard(ConceptionChance chance, String description) {
    String chanceText;
    int activeSegments;
    switch (chance) {
      case ConceptionChance.high:
        chanceText = 'High';
        activeSegments = 5;
        break;
      case ConceptionChance.medium:
        chanceText = 'Medium';
        activeSegments = 3;
        break;
      default:
        chanceText = 'Low';
        activeSegments = 1;
        break;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: roseSoft.withOpacity(0.2)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(children: [
              Icon(Icons.favorite_border, color: primary), 
              SizedBox(width: 8), 
              Text('CONCEPTION CHANCES', style: TextStyle(fontWeight: FontWeight.bold, color: primary, letterSpacing: 1.2))
            ]),
            const SizedBox(height: 12),
            Row(
              children: [
                ...List.generate(5, (index) => Expanded(
                  child: Container(height: 8, margin: const EdgeInsets.symmetric(horizontal: 2), decoration: BoxDecoration(
                    color: index < activeSegments ? primary : blushMedium,
                    borderRadius: BorderRadius.circular(4)
                  )),
                )),
                const SizedBox(width: 12),
                Text(chanceText, style: const TextStyle(fontWeight: FontWeight.bold, color: primary)),
              ],
            ),
            const SizedBox(height: 8),
            Text(description, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildCycleProgressCard(HomeDisplayData displayData) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white, 
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: roseSoft.withOpacity(0.2)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
        ),
        child: Column(
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Cycle Progress', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text('Day ${displayData.currentDay} of ${displayData.cycleLength}', style: const TextStyle(fontSize: 14, color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: displayData.nextPeriodProgress, backgroundColor: blushMedium, color: accentRose, minHeight: 10, borderRadius: BorderRadius.circular(5)),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 16, color: primary),
                const SizedBox(width: 8),
                Text('Period in ${displayData.daysUntilNextPeriod} days', style: const TextStyle(color: accentRose, fontWeight: FontWeight.bold)),
              ],
            )
          ],
        ),
      ),
    );
  }
  
  Widget _buildHealthInsightSection(HomeDisplayData displayData) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: blush, 
          borderRadius: BorderRadius.circular(16), 
          border: Border.all(color: roseSoft.withOpacity(0.3))
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Icon(Icons.auto_awesome, color: primary)
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Health Insight', style: TextStyle(color: berryDark, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(displayData.healthInsight, style: const TextStyle(color: berryDark, height: 1.5, fontSize: 14)),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildKeyMetricsSection(HomeDisplayData displayData) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.8,
        children: [
          _buildMetricCard(icon: Icons.water_drop, title: 'Ovulation', value: _ovulationValueText(displayData), subtitle: displayData.ovulationSubtitle),
          _buildMetricCard(icon: Icons.insights, title: 'Cycle length', value: '${displayData.cycleLength} days', subtitle: 'Your average cycle'),
        ],
      ),
    );
  }

  String _ovulationValueText(HomeDisplayData data) {
    if (data.daysUntilOvulation > 0) return 'In ${data.daysUntilOvulation} days';
    if (data.daysUntilOvulation == 0) return 'Today';
    return 'Passed';
  }

  Widget _buildMetricCard({required IconData icon, required String title, required String value, required String subtitle}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: roseSoft.withOpacity(0.1)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: primary, size: 20),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(color: accentRose, fontWeight: FontWeight.bold, fontSize: 12)),
            ],
          ),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _weekdayLabel(String label) {
    return SizedBox(
      width: 32,
      child: Center(
        child: Text(
          label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: accentRose),
        ),
      ),
    );
  }

  Widget _buildMonthCalendar(dynamic cycleBox) {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return const SizedBox.shrink();

    final box = Hive.isBoxOpen('cycle_history_box') ? Hive.box('cycle_history_box') : null;
    if (box == null) return const SizedBox.shrink();

    final now = DateTime.now();
    final year = now.year;
    final month = now.month;
    final daysInMonth = DateUtils.getDaysInMonth(year, month);
    final firstWeekday = DateTime(year, month, 1).weekday;

    final userCycles = box.values
        .where((e) => e is CycleLog && e.id.startsWith(userId))
        .cast<CycleLog>()
        .toList();

    int periodDayFor(DateTime d) {
      final date = DateTime(d.year, d.month, d.day);
      for (var c in userCycles) {
        final start = DateTime(c.startDate.year, c.startDate.month, c.startDate.day);
        final end = DateTime(c.endDate.year, c.endDate.month, c.endDate.day);
        if (!date.isBefore(start) && !date.isAfter(end)) {
          return date.difference(start).inDays + 1;
        }
      }
      return 0;
    }

    Color colorForPeriodDay(int dayOfPeriod) {
      if (dayOfPeriod <= 0) return Colors.white;
      const strengths = [1.0, 0.75, 0.5, 0.3, 0.15];
      final i = (dayOfPeriod - 1).clamp(0, 4);
      return Color.lerp(blush, primary, strengths[i])!;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(DateFormat('MMMM yyyy').format(now), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: roseSoft.withOpacity(0.2)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _weekdayLabel('M'),
                    _weekdayLabel('T'),
                    _weekdayLabel('W'),
                    _weekdayLabel('T'),
                    _weekdayLabel('F'),
                    _weekdayLabel('S'),
                    _weekdayLabel('S'),
                  ],
                ),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final maxW = constraints.maxWidth.isFinite && constraints.maxWidth > 0
                        ? constraints.maxWidth
                        : 300.0;
                    final cellWidth = (maxW - 6 * 6) / 7;
                    final totalCells = 42;
                    return Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: List.generate(totalCells, (index) {
                        if (index < firstWeekday - 1 || index >= firstWeekday - 1 + daysInMonth) {
                          return SizedBox(width: cellWidth, height: cellWidth);
                        }
                        final day = index - (firstWeekday - 1) + 1;
                        final d = DateTime(year, month, day);
                        final pDay = periodDayFor(d);
                        final isPeriod = pDay > 0;
                        return SizedBox(
                          width: cellWidth,
                          height: cellWidth,
                          child: GestureDetector(
                            onTap: () => _navigateTo(DailyLogScreen(initialDate: d)),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isPeriod ? colorForPeriodDay(pDay) : blushMedium.withOpacity(0.3),
                                borderRadius: BorderRadius.circular(8),
                                border: isPeriod ? null : Border.all(color: roseSoft.withOpacity(0.2)),
                              ),
                              child: Center(
                                child: Text('$day', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isPeriod ? Colors.white : Colors.grey.shade700)),
                              ),
                            ),
                          ),
                        );
                      }),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodaysLogsSection() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final List<MapEntry<String, String>> logItems = [];

    if (userId != null) {
      final symptomBox = Hive.isBoxOpen('symptom_log_box') ? Hive.box('symptom_log_box') : null;
      final cycleBox = Hive.isBoxOpen('cycle_history_box') ? Hive.box('cycle_history_box') : null;
      if (symptomBox != null) {
        final todaySymptoms = symptomBox.values
            .whereType<Symptom>()
            .where((s) => s.id.startsWith(userId) && DateUtils.isSameDay(s.date, today))
            .map((s) => MapEntry(s.name, 'Symptom'))
            .toList();
        logItems.addAll(todaySymptoms);
      }
      if (cycleBox != null) {
        final userCycles = cycleBox.values.whereType<CycleLog>().where((log) => log.id.startsWith(userId)).toList();
        for (final c in userCycles) {
          final start = DateTime(c.startDate.year, c.startDate.month, c.startDate.day);
          final end = DateTime(c.endDate.year, c.endDate.month, c.endDate.day);
          if (!today.isBefore(start) && !today.isAfter(end)) {
            final flowLabel = c.flowIntensity.toString().split('.').last;
            final flowDisplay = flowLabel.isEmpty ? flowLabel : '${flowLabel[0].toUpperCase()}${flowLabel.substring(1)}';
            logItems.add(MapEntry(flowDisplay, 'Period'));
            break;
          }
        }
      }
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Today\'s Logs', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            TextButton(onPressed: () => _navigateTo(const HistoryScreen()), child: const Text('View History', style: TextStyle(color: primary, fontWeight: FontWeight.bold)))
          ]),
        ),
        SizedBox(
          height: 140,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              if (logItems.isEmpty)
                _buildLogCtaCard()
              else
                ...logItems.map((e) => _buildLogItem(icon: _iconForLogType(e.value), value: e.key, type: e.value)),
              _buildLogItem(icon: Icons.add_circle_outline, value: 'Add', type: 'Log more', isCta: true),
            ],
          ),
        )
      ],
    );
  }

  IconData _iconForLogType(String type) {
    switch (type) {
      case 'Symptom': return Icons.bolt;
      case 'Period': return Icons.water_drop;
      default: return Icons.assignment;
    }
  }

  Widget _buildLogCtaCard() {
    return GestureDetector(
      onTap: () => _navigateTo(const DailyLogScreen()),
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: blushMedium.withOpacity(0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: roseSoft.withOpacity(0.4), style: BorderStyle.solid),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.edit_calendar, color: accentRose, size: 32),
            const SizedBox(height: 8),
            const Text('Log your day', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: berryDark)),
            const Text('Mood, symptoms, flow', style: TextStyle(fontSize: 10, color: accentRose)),
          ],
        ),
      ),
    );
  }

  Widget _buildLogItem({required IconData icon, required String value, required String type, bool isCta = false}) {
    final content = Container(
      width: 120,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCta ? blush.withOpacity(0.6) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isCta ? accentRose.withOpacity(0.4) : roseSoft.withOpacity(0.1)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(backgroundColor: isCta ? accentRose.withOpacity(0.2) : blush, radius: 24, child: Icon(icon, color: primary, size: 28)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          Text(type, style: const TextStyle(fontSize: 10, color: accentRose)),
        ],
      ),
    );
    if (isCta) {
      return GestureDetector(onTap: () => _navigateTo(const DailyLogScreen()), child: content);
    }
    return content;
  }

  Widget _buildBottomNav() {
    return BottomAppBar(
      color: Colors.white.withOpacity(0.95),
      elevation: 10,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(icon: Icons.home, label: 'Home', isSelected: true, onTap: () {}),
          _buildNavItem(icon: Icons.analytics, label: 'Insights', onTap: () => _navigateTo(const InsightsScreen())),
          _buildNavItem(icon: Icons.smart_toy_outlined, label: 'AI Chat', onTap: () => _navigateTo(const AiAssistantScreen())),
          _buildNavItem(icon: Icons.group, label: 'Partner', onTap: () => _navigateTo(const MemberSharingScreen())),
          _buildNavItem(icon: Icons.person, label: 'Profile', onTap: () => _navigateTo(const ProfileScreen())),
        ],
      ),
    );
  }

  Widget _buildNavItem({required IconData icon, required String label, bool isSelected = false, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? primary : accentRose.withOpacity(0.6)),
            Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isSelected ? primary : accentRose.withOpacity(0.6)))
          ],
        ),
      ),
    );
  }
}
