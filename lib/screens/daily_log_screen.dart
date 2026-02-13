import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:period_tracking/screens/ai_assistant_screen.dart';
import 'package:period_tracking/view_models/daily_log_view_model.dart';

const Color primaryColor = Color(0xFFa01c3f);
const Color backgroundLight = Color(0xFFfffafb);
const Color cardLight = Color(0xFFffffff);
const Color heavyFlowColor = Color(0xFF8b0000);
const Color mediumFlowColor = Color(0xFFe31837);
const Color lightFlowColor = Color(0xFFff4d6d);
const Color spottingFlowColor = Color(0xFFffccd5);
const Color textMuted = Color(0xFFa1a1aa); // slate-400

class DailyLogScreen extends StatefulWidget {
  final DateTime? initialDate;
  const DailyLogScreen({super.key, this.initialDate});

  @override
  State<DailyLogScreen> createState() => _DailyLogScreenState();
}

class _DailyLogScreenState extends State<DailyLogScreen> {
  late final DailyLogViewModel _viewModel;
  late DateTime _focusedDate;

  String? _selectedFlow;
  final Set<String> _selectedSymptoms = {};
  bool _noPeriod = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _viewModel = DailyLogViewModel();
    _focusedDate = DateUtils.dateOnly(widget.initialDate ?? DateTime.now());
    _loadData();
  }

  void _loadData() {
    _viewModel.loadDataForDate(_focusedDate, (flow, symptoms, noPeriod) {
      setState(() {
        _selectedFlow = flow;
        _selectedSymptoms.clear();
        _selectedSymptoms.addAll(symptoms);
        _noPeriod = noPeriod;
      });
    });
  }

  Future<void> _saveLog() async {
    if (_isSaving) return;

    setState(() => _isSaving = true);

    final result = await _viewModel.saveLog(_focusedDate, _noPeriod, _selectedFlow, _selectedSymptoms);

    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result), backgroundColor: primaryColor, duration: const Duration(seconds: 1)),
      );
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  Future<void> _logPastPeriodStart() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.subtract(const Duration(days: 14)),
      firstDate: DateTime(now.year - 1),
      lastDate: now.subtract(const Duration(days: 1)),
    );
    if (picked == null || !mounted) return;
    setState(() => _isSaving = true);
    final result = await _viewModel.savePastPeriodStart(picked);
    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result), backgroundColor: primaryColor, duration: const Duration(seconds: 2)),
      );
      Navigator.of(context).pop(result);
    }
  }

  void _navigateToAiAssistant() {
    Navigator.of(context).push(MaterialPageRoute(builder: (context) => const AiAssistantScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFlowSection(),
                  const SizedBox(height: 32),
                  _buildSymptomsSection(),
                  const SizedBox(height: 32),
                  _buildDailyNoteSection(),
                  const SizedBox(height: 100), // Padding for save button
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: _buildSaveButton(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildHeader() {
    final now = DateTime.now();
    final isCurrentMonth = _focusedDate.year == now.year && _focusedDate.month == now.month;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left, color: primaryColor, size: 28),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                Row(
                  children: [
                    IconButton(icon: const Icon(Icons.chevron_left, color: primaryColor), onPressed: () => setState(() => _focusedDate = DateTime(_focusedDate.year, _focusedDate.month - 1, _focusedDate.day))),
                    Text(DateFormat('MMMM yyyy').format(_focusedDate), style: const TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 18)),
                    IconButton(
                      icon: const Icon(Icons.chevron_right, color: primaryColor),
                      onPressed: isCurrentMonth ? null : () => setState(() => _focusedDate = DateTime(_focusedDate.year, _focusedDate.month + 1, _focusedDate.day)),
                    ),
                  ],
                ),
                const SizedBox(width: 48), // To balance the back button
              ],
            ),
            const SizedBox(height: 16),
            _buildDateScroller(),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _isSaving ? null : _logPastPeriodStart,
              icon: const Icon(Icons.event, size: 18, color: primaryColor),
              label: const Text('Log past period start', style: TextStyle(color: primaryColor, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateScroller() {
    final now = DateTime.now();
    final daysInMonth = DateUtils.getDaysInMonth(_focusedDate.year, _focusedDate.month);

    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: daysInMonth,
        itemBuilder: (context, index) {
          final date = DateTime(_focusedDate.year, _focusedDate.month, index + 1);
          final isSelected = DateUtils.isSameDay(date, _focusedDate);
          final isFuture = date.isAfter(now);

          return GestureDetector(
            onTap: isFuture ? null : () {
              setState(() => _focusedDate = date);
              _loadData();
            },
            child: Opacity(
              opacity: isFuture ? 0.5 : 1.0,
              child: Container(
                width: 56, height: 80,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: isSelected && !isFuture ? primaryColor : cardLight,
                  borderRadius: BorderRadius.circular(16),
                  border: isSelected && !isFuture ? null : Border.all(color: Colors.pink.shade50),
                  boxShadow: isSelected && !isFuture ? [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))] : [],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(DateFormat('E').format(date).toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isSelected && !isFuture ? Colors.white.withOpacity(0.8) : textMuted)),
                    const SizedBox(height: 4),
                    Text(date.day.toString(), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isSelected && !isFuture ? Colors.white : Colors.grey.shade700)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFlowSection() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Menstrual Flow', style: TextStyle(color: primaryColor, fontSize: 20, fontWeight: FontWeight.bold)),
            Row(
              children: [
                const Text('No period', style: TextStyle(color: textMuted, fontSize: 12, fontWeight: FontWeight.w500)),
                const SizedBox(width: 8),
                Switch(value: _noPeriod, onChanged: (val) => setState(() => _noPeriod = val), activeColor: primaryColor),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: _noPeriod ? 0.5 : 1.0,
          child: IgnorePointer(
            ignoring: _noPeriod,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.pink.shade50.withOpacity(0.5), borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  _buildFlowButton('Spotting', spottingFlowColor, Colors.black),
                  _buildFlowButton('Light', lightFlowColor, Colors.white),
                  _buildFlowButton('Medium', mediumFlowColor, Colors.white),
                  _buildFlowButton('Heavy', heavyFlowColor, Colors.white),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFlowButton(String flow, Color color, Color textColor) {
    bool isSelected = _selectedFlow == flow;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedFlow = flow),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
            border: isSelected ? Border.all(color: Colors.white, width: 2) : null,
            boxShadow: isSelected ? [BoxShadow(color: color.withOpacity(0.5), blurRadius: 8, offset: const Offset(0, 4))] : [],
          ),
          child: Center(child: Text(flow, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: textColor))),
        ),
      ),
    );
  }
  
  Widget _buildSymptomsSection() {
    final symptoms = {
      'Cramps': Icons.healing,
      'Bloating': Icons.bubble_chart,
      'Headache': Icons.bolt,
      'Happy': Icons.sentiment_satisfied,
      'Irritable': Icons.sentiment_dissatisfied,
      'Fatigue': Icons.bedtime,
    };
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Symptoms & Mood', style: TextStyle(color: primaryColor, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: symptoms.entries.map((entry) {
            final isSelected = _selectedSymptoms.contains(entry.key);
            return GestureDetector(
              onTap: () => setState(() {
                if (isSelected) _selectedSymptoms.remove(entry.key); else _selectedSymptoms.add(entry.key);
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: isSelected ? primaryColor : cardLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isSelected ? Colors.transparent : Colors.pink.shade50),
                  boxShadow: isSelected 
                    ? [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))]
                    : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: isSelected ? Colors.white.withOpacity(0.2) : Colors.pink.shade50,
                      child: Icon(entry.value, size: 28, color: isSelected ? Colors.white : primaryColor),
                    ),
                    const SizedBox(height: 8),
                    Text(entry.key, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : Colors.grey.shade700)),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDailyNoteSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Daily Note', style: TextStyle(color: primaryColor, fontSize: 20, fontWeight: FontWeight.bold)),
            GestureDetector(
              onTap: _navigateToAiAssistant,
              child: const Text('Ask AI More', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold, decoration: TextDecoration.underline)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          maxLines: 3,
          decoration: InputDecoration(
            filled: true,
            fillColor: cardLight,
            hintText: 'How are you feeling today?',
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.pink.shade50)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.pink.shade50)),
          ),
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: ElevatedButton.icon(
        icon: _isSaving ? Container(width: 20, height: 20, child: const CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save, color: Colors.white, size: 20),
        label: const Text('Save Daily Log', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        onPressed: _isSaving ? null : _saveLog, // Disable button while saving
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 10,
          shadowColor: primaryColor.withOpacity(0.4),
        ),
      ),
    );
  }
}
