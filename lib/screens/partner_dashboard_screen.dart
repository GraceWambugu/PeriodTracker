import 'dart:io';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:period_tracking/screens/ai_assistant_screen.dart';
import 'package:period_tracking/screens/profile_screen.dart';
import 'package:period_tracking/view_models/partner_dashboard_view_model.dart';

// Re-using the same color theme
const Color primary = Color(0xFFE11D48);
const Color roseSoft = Color(0xFFFDA4AF);
const Color blush = Color(0xFFFFF1F2);
const Color blushMedium = Color(0xFFFFE4E6);
const Color berryDark = Color(0xFF881337);
const Color backgroundLight = Color(0xFFFFF9F9);
const Color accentRose = Color(0xFFFB7185);

class PartnerDashboardScreen extends StatefulWidget {
  const PartnerDashboardScreen({super.key});

  @override
  State<PartnerDashboardScreen> createState() => _PartnerDashboardScreenState();
}

class _PartnerDashboardScreenState extends State<PartnerDashboardScreen> {
  late final PartnerDashboardViewModel _viewModel;
  PartnerDisplayData? _displayData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _viewModel = PartnerDashboardViewModel();
    _loadData();
  }

  Future<void> _loadData() async {
    final data = await _viewModel.getDisplayData();
    setState(() {
      _displayData = data;
      _isLoading = false;
    });
    if (data != null) _recordPartnerView(data.memberId);
  }

  /// Record that the partner is viewing this member's dashboard (so member can see "last viewed").
  Future<void> _recordPartnerView(String memberId) async {
    final partnerId = FirebaseAuth.instance.currentUser?.uid;
    if (partnerId == null || memberId.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection('partner_dashboard_views')
          .doc(memberId)
          .set({
        'lastViewedAt': FieldValue.serverTimestamp(),
        'partnerId': partnerId,
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  void _navigateTo(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _displayData == null
              ? const Center(child: Text('Not linked with a member yet.'))
              : _buildDashboard(_displayData!),
      bottomNavigationBar: _displayData == null ? null : _buildPartnerBottomNav(_displayData!),
    );
  }

  Widget _buildPartnerBottomNav(PartnerDisplayData data) {
    return BottomAppBar(
      color: Colors.white.withOpacity(0.95),
      elevation: 10,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.home, 'Home', true),
          _navItem(Icons.smart_toy_outlined, 'AI Chat', false, onTap: () => _navigateTo(AiAssistantScreen(isPartnerMode: true, memberIdForContext: data.memberId))),
          _navItem(Icons.person, 'Profile', false, onTap: () => _navigateTo(const ProfileScreen())),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, bool isSelected, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? primary : accentRose.withOpacity(0.6)),
            Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isSelected ? primary : accentRose.withOpacity(0.6))),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard(PartnerDisplayData data) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          backgroundColor: backgroundLight.withOpacity(0.8),
          pinned: true,
          floating: true,
          elevation: 0,
          title: _buildHeader(data),
          automaticallyImplyLeading: false,
          toolbarHeight: 70,
        ),
        SliverList(
          delegate: SliverChildListDelegate([
            _buildCycleSection(data),
            const SizedBox(height: 24),
            _buildHealthInsightSection(data),
            const SizedBox(height: 24),
            _buildKeyMetricsSection(data),
          ]),
        ),
      ],
    );
  }

  Widget _buildHeader(PartnerDisplayData data) {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    return Row(
      children: [
        ValueListenableBuilder(
          valueListenable: Hive.box('user_profile_box').listenable(),
          builder: (context, box, _) {
            final path = userId != null ? box.get('${userId}_photo_path') : null;
            final hasPhoto = path is String && path.isNotEmpty && File(path).existsSync();
            return CircleAvatar(
              radius: 20,
              backgroundColor: blushMedium,
              backgroundImage: hasPhoto ? FileImage(File(path as String)) : null,
              child: hasPhoto ? null : const Icon(Icons.favorite, color: accentRose),
            );
          },
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Viewing ${data.memberName}\'s Dashboard', style: const TextStyle(fontSize: 14, color: accentRose, fontWeight: FontWeight.w600)),
            const Text('Partner View', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
          ],
        ),
      ],
    );
  }

  Widget _buildCycleSection(PartnerDisplayData data) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24.0),
      child: Column(children: [
        _buildCycleRing(data),
        const SizedBox(height: 24),
        _buildCycleProgressCard(data),
      ]),
    );
  }

  Widget _buildCycleRing(PartnerDisplayData data) {
    return Container(
      width: 256, height: 256,
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: blushMedium, width: 12))),
          SizedBox(
            width: 256, height: 256,
            child: Transform.rotate(
              angle: math.pi / 4,
              child: CircularProgressIndicator(value: data.nextPeriodProgress, strokeWidth: 12, color: accentRose, backgroundColor: Colors.transparent),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('DAY', style: TextStyle(color: accentRose, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 2.0)),
              Text('${data.currentDay}', style: const TextStyle(fontSize: 60, fontWeight: FontWeight.w800, color: Colors.black87, height: 1.1)),
              Text(data.cyclePhase, style: const TextStyle(color: primary, fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCycleProgressCard(PartnerDisplayData data) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: roseSoft.withOpacity(0.2)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
        ),
        child: Column(
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Cycle Progress', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text('Day ${data.currentDay} of ${data.cycleLength}', style: const TextStyle(fontSize: 14, color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: data.nextPeriodProgress, backgroundColor: blushMedium, color: accentRose, minHeight: 10, borderRadius: BorderRadius.circular(5)),
            const SizedBox(height: 12),
            Row(children: [
              const Icon(Icons.calendar_today, size: 16, color: primary),
              const SizedBox(width: 8),
              Text('Period in ${data.daysUntilNextPeriod} days', style: const TextStyle(color: accentRose, fontWeight: FontWeight.bold)),
            ])
          ],
        ),
      ),
    );
  }
  
  Widget _buildHealthInsightSection(PartnerDisplayData data) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: blush, borderRadius: BorderRadius.circular(16), 
          border: Border.all(color: roseSoft.withOpacity(0.3))
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: const Icon(Icons.support_agent, color: primary) // Changed icon
          ),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Partner Tip', style: TextStyle(color: berryDark, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(data.partnerInsight, style: const TextStyle(color: berryDark, height: 1.5, fontSize: 14)),
          ]))
        ]),
      ),
    );
  }

  Widget _buildKeyMetricsSection(PartnerDisplayData data) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: GridView.count(
        crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 16, mainAxisSpacing: 16, childAspectRatio: 1.8,
        children: [
          _buildMetricCard(icon: Icons.water_drop, title: 'Ovulation', value: 'In 2 days', subtitle: 'High fertility window'),
          _buildMetricCard(icon: Icons.insights, title: 'Cycle length', value: '${data.cycleLength} days', subtitle: 'Member\'s average'),
        ],
      ),
    );
  }

  Widget _buildMetricCard({required IconData icon, required String title, required String value, required String subtitle}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: roseSoft.withOpacity(0.1)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
              Icon(icon, color: primary, size: 20),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(color: accentRose, fontWeight: FontWeight.bold, fontSize: 12)),
          ]),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ]),
    );
  }
}
