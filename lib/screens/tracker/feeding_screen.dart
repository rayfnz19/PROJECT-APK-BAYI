import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FeedingScreen extends StatefulWidget {
  final String childId;
  const FeedingScreen({super.key, required this.childId});

  @override
  State<FeedingScreen> createState() => _FeedingScreenState();
}

class _FeedingScreenState extends State<FeedingScreen> {
  String _selectedAmount = '120ml';
  String _selectedFoodType = 'Formula';
  DateTime _selectedDateTime = DateTime.now();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _customAmountController = TextEditingController();
  bool _isLoading = false;

  final List<String> _amounts = [
    '30ml', '60ml', '90ml', '120ml', '150ml', 
    '180ml', '210ml', '240ml', 'Custom'
  ];

  final List<String> _foodTypes = [
    'Formula', 'Breast milk', 'Rice cereal', 
    'Oatmeal', 'Pureed fruit', 'Pureed veggie', 
    'Mashed banana', 'Baby yogurt', 'Other'
  ];

  Future<void> _selectTime(BuildContext context) async {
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

  Future<void> _saveFeedingData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final supabase = Supabase.instance.client;
      
      int numericAmount = int.tryParse(_selectedAmount.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

      await supabase.from('feeding_logs').insert({
        'child_id': widget.childId,
        'amount_ml': numericAmount,
        'feeding_type': _selectedFoodType,
        'logged_time': _selectedDateTime.toIso8601String(),
        'notes': _notesController.text.trim(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Feeding entry saved successfully! 🐝')),
      );
      Navigator.pop(context); 
    } catch (e) {
      if (!mounted) return;
      debugPrint('DETAIL ERROR SUPABASE: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String get _formattedTime {
    final hour = _selectedDateTime.hour;
    final minute = _selectedDateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final formattedHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$formattedHour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.purple),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Row(
          children: [
            Icon(Icons.local_drink_rounded, color: Colors.purple),
            SizedBox(width: 8),
            Text(
              'Feeding',
              style: TextStyle(color: Colors.purple, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('TIME'),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => _selectTime(context),
              child: InputDecorator(
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  suffixIcon: const Icon(Icons.access_time, color: Colors.grey),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                child: Text(
                  _formattedTime,
                  style: const TextStyle(fontSize: 16, color: Colors.black87),
                ),
              ),
            ),
            const SizedBox(height: 20),

            _buildSectionTitle('AMOUNT'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _amounts.map((amount) {
                final isSelected = _selectedAmount == amount || (amount == 'Custom' && !_amounts.contains(_selectedAmount) && _selectedAmount != 'Custom');
                return ChoiceChip(
                  label: Text(amount == 'Custom' && !_amounts.contains(_selectedAmount) && _selectedAmount != 'Custom' ? _selectedAmount : amount),
                  selected: isSelected,
                  selectedColor: Colors.pink[100],
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.pink[800] : Colors.black87,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: isSelected ? Colors.pink.shade200 : Colors.grey.shade300,
                    ),
                  ),
                  onSelected: (selected) async {
                    if (!selected) return;

                    if (amount == 'Custom') {
                      _customAmountController.clear();
                      final String? customValue = await showDialog<String>(
                        context: context,
                        builder: (context) {
                          return AlertDialog(
                            title: const Text('Custom Amount'),
                            content: TextField(
                              controller: _customAmountController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                hintText: 'Masukkan jumlah (cth: 135)',
                                suffixText: 'ml',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Batal'),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent),
                                onPressed: () => Navigator.pop(context, _customAmountController.text.trim()),
                                child: const Text('Simpan', style: TextStyle(color: Colors.white)),
                              ),
                            ],
                          );
                        },
                      );

                      if (customValue != null && customValue.isNotEmpty) {
                        setState(() {
                          _selectedAmount = '$customValue ml';
                        });
                      }
                    } else {
                      setState(() {
                        _selectedAmount = amount;
                      });
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            _buildSectionTitle('FOOD / MILK TYPE'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _foodTypes.map((type) {
                final isSelected = _selectedFoodType == type;
                return ChoiceChip(
                  label: Text(type),
                  selected: isSelected,
                  selectedColor: Colors.pink[100],
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.pink[800] : Colors.black87,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: isSelected ? Colors.pink.shade200 : Colors.grey.shade300,
                    ),
                  ),
                  onSelected: (selected) {
                    setState(() {
                      _selectedFoodType = type;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            _buildSectionTitle('NOTES'),
            const SizedBox(height: 8),
            TextField(
              controller: _notesController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Any notes about this feed...',
                hintStyle: TextStyle(color: Colors.grey[400]),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pinkAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  elevation: 0,
                ),
                onPressed: _isLoading ? null : _saveFeedingData,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Save Entry 🐝',
                        style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: Colors.grey[600],
        letterSpacing: 0.5,
      ),
    );
  }
}