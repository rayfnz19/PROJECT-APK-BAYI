import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MedicationScreen extends StatefulWidget {
  final String childId;
  const MedicationScreen({super.key, required this.childId});

  @override
  State<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends State<MedicationScreen> {
  final TextEditingController _medicineController = TextEditingController();
  final TextEditingController _dosageController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  DateTime _selectedDateTime = DateTime.now();
  bool _isLoading = false;

  final List<String> _popularMedicines = ['Vitamin D', 'Gripe water', 'Probiotic', 'Paracetamol', 'Ibuprofen'];
  final List<String> _popularDosages = ['0.5ml', '1ml', '2ml', '5ml', '1 drop'];

  Future<void> _selectDateTime(BuildContext context) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (pickedDate != null) {
      if (!mounted) return;
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
      );
      if (pickedTime != null) {
        setState(() {
          _selectedDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  Future<void> _saveData() async {
    setState(() => _isLoading = true);
    try {
      final supabase = Supabase.instance.client;

      await supabase.from('medication_logs').insert({
        'child_id': widget.childId,
        'medicine_name': _medicineController.text.trim(),
        'dosage': _dosageController.text.trim(),
        'logged_time': _selectedDateTime.toIso8601String(),
        'notes': _notesController.text.trim(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Medication entry saved successfully! 🐝')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      debugPrint('DETAIL ERROR SUPABASE: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final timeFormatted = TimeOfDay.fromDateTime(_selectedDateTime).format(context);
    const tealThemeColor = Colors.teal;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: tealThemeColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: const [
             Icon(Icons.medical_services, color: Colors.teal),
            SizedBox(width: 8),
            Text('Medicine', style: TextStyle(color: tealThemeColor, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('TIME', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => _selectDateTime(context),
              child: InputDecorator(
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  suffixIcon: const Icon(Icons.access_time, color: Colors.grey),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
                child: Text(timeFormatted, style: const TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 20),
            const Text('MEDICINE NAME', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _popularMedicines.map((med) {
                return ChoiceChip(
                  label: Text(med),
                  selected: _medicineController.text == med,
                  selectedColor: tealThemeColor.shade100,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(color: _medicineController.text == med ? tealThemeColor.shade900 : Colors.black87),
                  onSelected: (selected) {
                    setState(() {
                      _medicineController.text = selected ? med : '';
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _medicineController,
              decoration: InputDecoration(
                hintText: 'Or type medicine name...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 20),
            const Text('DOSE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _popularDosages.map((dose) {
                return ChoiceChip(
                  label: Text(dose),
                  selected: _dosageController.text == dose,
                  selectedColor: tealThemeColor.shade100,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(color: _dosageController.text == dose ? tealThemeColor.shade900 : Colors.black87),
                  onSelected: (selected) {
                    setState(() {
                      _dosageController.text = selected ? dose : '';
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _dosageController,
              decoration: InputDecoration(
                hintText: 'Or enter dose...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 20),
            const Text('NOTES', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 8),
            TextField(
              controller: _notesController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Reason, reaction, prescribed by...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: tealThemeColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                ),
                onPressed: _isLoading ? null : _saveData,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Save Entry 🐝', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}