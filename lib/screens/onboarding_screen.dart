import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive/hive.dart';
import 'package:period_tracking/models/cycle_log.dart';
import 'package:period_tracking/models/user_health_profile.dart';
import 'package:period_tracking/screens/home_screen.dart';

// Match signup_screen styling
const Color _primaryColor = Color(0xFFE11D48);
const Color _backgroundColor = Color(0xFFFFF9F9);
const Color _cardColor = Color(0xFFFFFFFF);
const Color _textColor = Color(0xFF1F2937);
const Color _hintColor = Color(0xFF9CA3AF);

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  DateTime? _lastPeriodStart;
  int _cycleLength = 28;
  int _periodLength = 5;
  bool _isLoading = false;

  static const List<int> _cycleLengthOptions = [21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40];
  static const List<int> _periodLengthOptions = [3, 4, 5, 6, 7, 8];

  Future<void> _pickLastPeriodDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastPeriodStart ?? now.subtract(const Duration(days: 14)),
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: _primaryColor),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _lastPeriodStart = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _completeOnboarding() async {
    if (_lastPeriodStart == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select when your last period started')),
      );
      return;
    }

    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    setState(() => _isLoading = true);

    final profileBox = Hive.box('user_profile_box');
    final cycleBox = Hive.box('cycle_history_box');

    final start = DateTime(_lastPeriodStart!.year, _lastPeriodStart!.month, _lastPeriodStart!.day);
    final end = start.add(Duration(days: _periodLength - 1));

    final profile = profileBox.get(userId) as UserHealthProfile?;
    final updatedProfile = UserHealthProfile(
      id: userId,
      cycleLength: _cycleLength,
      periodLength: _periodLength,
      cycleType: profile?.cycleType ?? CycleType.regular,
      linkedMemberId: profile?.linkedMemberId,
    );
    await profileBox.put(userId, updatedProfile);

    final cycleId = '$userId-${start.year}-${start.month}-${start.day}';
    final cycle = CycleLog(
      id: cycleId,
      startDate: start,
      endDate: end,
      flowIntensity: FlowIntensity.medium,
    );
    await cycleBox.put(cycleId, cycle);

    setState(() => _isLoading = false);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Set up your cycle', style: TextStyle(color: _textColor, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'A few quick questions',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _textColor),
              ),
              const SizedBox(height: 8),
              const Text(
                'We\'ll use this to predict your next period and show insights.',
                style: TextStyle(fontSize: 16, color: _hintColor),
              ),
              const SizedBox(height: 32),

              // Last period start
              const Text('When did your last period start?', style: TextStyle(fontWeight: FontWeight.w600, color: _textColor, fontSize: 16)),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _pickLastPeriodDate,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                  decoration: BoxDecoration(
                    color: _cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _lastPeriodStart != null ? _primaryColor : Colors.grey.shade200, width: 2),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today, color: _primaryColor),
                      const SizedBox(width: 12),
                      Text(
                        _lastPeriodStart != null
                            ? '${_lastPeriodStart!.day}/${_lastPeriodStart!.month}/${_lastPeriodStart!.year}'
                            : 'Tap to choose date',
                        style: TextStyle(fontSize: 16, color: _lastPeriodStart != null ? _textColor : _hintColor),
                      ),
                      const Spacer(),
                      const Icon(Icons.chevron_right, color: _hintColor),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Cycle length
              const Text('How long is your cycle (days)?', style: TextStyle(fontWeight: FontWeight.w600, color: _textColor, fontSize: 16)),
              const SizedBox(height: 8),
              const Text('From day 1 of one period to day 1 of the next. Common: 28 days.', style: TextStyle(fontSize: 13, color: _hintColor)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _cycleLength,
                    isExpanded: true,
                    icon: const Icon(Icons.arrow_drop_down, color: _primaryColor),
                    items: _cycleLengthOptions.map((d) => DropdownMenuItem(value: d, child: Text('$d days'))).toList(),
                    onChanged: (v) => setState(() => _cycleLength = v ?? 28),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Period length
              const Text('How many days does your period usually last?', style: TextStyle(fontWeight: FontWeight.w600, color: _textColor, fontSize: 16)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _periodLength,
                    isExpanded: true,
                    icon: const Icon(Icons.arrow_drop_down, color: _primaryColor),
                    items: _periodLengthOptions.map((d) => DropdownMenuItem(value: d, child: Text('$d days'))).toList(),
                    onChanged: (v) => setState(() => _periodLength = v ?? 5),
                  ),
                ),
              ),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _completeOnboarding,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isLoading
                      ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Done — see my predictions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
