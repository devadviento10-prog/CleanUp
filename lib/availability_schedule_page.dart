import 'package:flutter/material.dart';
import 'services/profile_service.dart';

class AvailabilitySchedulePage extends StatefulWidget {
  const AvailabilitySchedulePage({super.key});

  @override
  State<AvailabilitySchedulePage> createState() => _AvailabilitySchedulePageState();
}

class _AvailabilitySchedulePageState extends State<AvailabilitySchedulePage> {
  bool _isSaving = false;
  final Map<String, bool> _days = {
    'Mon': true,
    'Tue': true,
    'Wed': true,
    'Thu': true,
    'Fri': true,
    'Sat': false,
    'Sun': false,
  };
  final _startController = TextEditingController(text: '08:00 AM');
  final _endController = TextEditingController(text: '06:00 PM');

  @override
  void dispose() {
    _startController.dispose();
    _endController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await ProfileService.instance.updateCleanerSchedule(
        workDays: _days,
        startTime: _startController.text.trim(),
        endTime: _endController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Availability schedule saved.')));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save schedule: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Availability Schedule'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Available Days', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _days.keys.map((day) {
                final enabled = _days[day] ?? false;
                return FilterChip(
                  selected: enabled,
                  label: Text(day),
                  onSelected: (value) => setState(() => _days[day] = value),
                  selectedColor: const Color(0xFF34C759).withOpacity(0.2),
                  checkmarkColor: const Color(0xFF34C759),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            const Text('Working Hours', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: _startController,
              decoration: InputDecoration(
                labelText: 'Start time',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _endController,
              decoration: InputDecoration(
                labelText: 'End time',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF34C759)),
                child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : const Text('Save Schedule', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
