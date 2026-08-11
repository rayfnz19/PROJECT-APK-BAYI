import 'package:flutter/material.dart';
import 'growth_tab_screen.dart';

class GrowthScreen extends StatelessWidget {
  final String childId;
  const GrowthScreen({super.key, required this.childId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Child Growth Tracking'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: GrowthTabScreen(childId: childId),
    );
  }
}