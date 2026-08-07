import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import '../../core/app_colors.dart';
import '../../widgets/decorative_background.dart';

class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  final _recorder = AudioRecorder();
  bool _isRecording = false;
  int _seconds = 0;
  Timer? _timer;
  static const _maxSeconds = 30;

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      final path = await _recorder.stop();
      _timer?.cancel();
      setState(() {
        _isRecording = false;
        _seconds = 0;
      });
      if (path != null && mounted) {
        _showResultSheet(path);
      }
      return;
    }

    // Di web, prompt izin mic sudah otomatis muncul dari browser begitu
    // _recorder.start() dipanggil, jadi permission_handler cuma dipakai
    // untuk mobile (permission_handler gak fully support web).
    if (!kIsWeb) {
      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        final status = await Permission.microphone.request();
        if (!status.isGranted) return;
      }
    }

    // path_provider gak punya filesystem beneran di web, jadi filePath
    // di web cuma dipakai sebagai nama internal (record package akan
    // simpan hasil rekaman sebagai blob URL di browser).
    final String filePath;
    if (kIsWeb) {
      filePath = 'baby_record_${DateTime.now().millisecondsSinceEpoch}.webm';
    } else {
      final dir = await getTemporaryDirectory();
      filePath =
          '${dir.path}/baby_record_${DateTime.now().millisecondsSinceEpoch}.m4a';
    }

    await _recorder.start(const RecordConfig(), path: filePath);
    setState(() => _isRecording = true);

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _seconds++);
      if (_seconds >= _maxSeconds) {
        _toggleRecording();
      }
    });
  }

  void _showResultSheet(String path) {
    // TODO: sambungkan ke model/API analisis suara bayi kalau ada.
    // Untuk sekarang cuma nampilin placeholder hasil sesuai UX awal.
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.child_care, size: 48, color: AppColors.primary),
            const SizedBox(height: 12),
            const Text(
              'Sepertinya bayi kamu sedang lapar',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            const Text(
              'Hasil analisis berdasarkan pola suara tangisan.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  String get _timerLabel {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecorativeBackground(
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _toggleRecording,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: Colors.black87,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isRecording ? Icons.stop : Icons.mic,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _isRecording ? _timerLabel : '00:$_maxSeconds',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 40),
              // Asset ini udah termasuk baby waving + bubble "press the button",
              // jadi gak perlu widget teks terpisah lagi.
              Image.asset(
                'assets/images/press_the_button.png',
                width: 190,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.child_care,
                  size: 100,
                  color: AppColors.primary,
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
