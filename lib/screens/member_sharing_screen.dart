import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';

const Color primaryColor = Color(0xFFE11D48);
const Color backgroundColor = Color(0xFFFFF9F9);

class MemberSharingScreen extends StatefulWidget {
  const MemberSharingScreen({super.key});

  @override
  State<MemberSharingScreen> createState() => _MemberSharingScreenState();
}

/// Alphanumeric chars for short code (no 0/O, 1/I/L to avoid confusion).
const String _codeChars = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';

class _MemberSharingScreenState extends State<MemberSharingScreen> {
  Timer? _timer;
  /// Full payload for QR (unchanged): partner scans this.
  String _qrPayload = '';
  /// Short 4-char code for display only; changes every 10 seconds like the QR.
  String _shortCode = '';

  @override
  void initState() {
    super.initState();
    _generateCode();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _generateCode());
  }

  void _generateCode() {
    final userId = FirebaseAuth.instance.currentUser?.uid ?? 'no-user-id';
    final timestamp = (DateTime.now().millisecondsSinceEpoch / 10000).round();
    final payload = '$userId:$timestamp';
    // Deterministic 4-char code from (userId, timestamp) so it stays in sync with QR
    final n = (userId.hashCode.abs() + timestamp) % (_codeChars.length * _codeChars.length * _codeChars.length * _codeChars.length);
    String code = '';
    var x = n;
    for (int i = 0; i < 4; i++) {
      code += _codeChars[x % _codeChars.length];
      x ~/= _codeChars.length;
    }
    setState(() {
      _qrPayload = payload;
      _shortCode = code;
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // Important to prevent memory leaks
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black87), onPressed: () => Navigator.of(context).pop()),
        title: const Text('Share with Partner', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'Ask your partner to scan this QR code from their app to link your accounts.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 32),
            if (_qrPayload.isNotEmpty)
              Center(
                child: QrImageView(
                  data: _qrPayload,
                  version: QrVersions.auto,
                  size: 250.0,
                ),
              )
            else
              const CircularProgressIndicator(),
            const SizedBox(height: 32),
            const Row(children: [Expanded(child: Divider()), Padding(padding: EdgeInsets.symmetric(horizontal: 8.0), child: Text('OR', style: TextStyle(color: Colors.grey))), Expanded(child: Divider())]),
            const SizedBox(height: 16),
            const Text('Share this code (changes every 10 sec):', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 8),
            if (_shortCode.isNotEmpty)
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.pink.shade50),
                    ),
                    child: Text(_shortCode, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 8)),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _qrPayload));
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Full code copied. Partner can paste it in their app.'), duration: Duration(seconds: 2)));
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Copy full code (for partner to paste)'),
                    style: TextButton.styleFrom(foregroundColor: primaryColor),
                  ),
                ],
              )
            else
              const SizedBox(height: 50),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
