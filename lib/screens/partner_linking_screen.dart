import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:period_tracking/models/user_health_profile.dart';
import 'package:period_tracking/screens/partner_dashboard_screen.dart';

const Color primaryColor = Color(0xFFF20D46);
const Color backgroundColor = Color(0xFFFCF8F9);

class PartnerLinkingScreen extends StatefulWidget {
  const PartnerLinkingScreen({super.key});

  @override
  State<PartnerLinkingScreen> createState() => _PartnerLinkingScreenState();
}

class _PartnerLinkingScreenState extends State<PartnerLinkingScreen> {
  final MobileScannerController controller = MobileScannerController();
  final TextEditingController _codeController = TextEditingController();
  bool _isLinking = false;

  /// Parse QR payload "memberId:timestamp" and link partner to that member, then go to dashboard.
  Future<void> _onScanSuccess(BuildContext context, String code) async {
    if (_isLinking) return;
    controller.stop();

    final partnerId = FirebaseAuth.instance.currentUser?.uid;
    if (partnerId == null) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please sign in again.')));
      return;
    }

    final parts = code.trim().split(':');
    final memberId = parts.isNotEmpty ? parts.first.trim() : '';
    if (memberId.isEmpty) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid code. Scan your partner\'s QR code.')));
      return;
    }
    if (memberId == partnerId) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You cannot link to yourself. Scan your partner\'s code.')));
      return;
    }

    setState(() => _isLinking = true);

    try {
      final profileBox = Hive.box('user_profile_box');
      // Don't check for member's profile on partner's device - the member's data lives on their device.
      // Just save the link; the dashboard will show placeholder data until you add cloud sync.

      final raw = profileBox.get(partnerId);
      final existing = raw is UserHealthProfile ? raw : null;
      final updated = UserHealthProfile(
        id: partnerId,
        cycleLength: existing?.cycleLength ?? 28,
        periodLength: existing?.periodLength ?? 5,
        cycleType: existing?.cycleType ?? CycleType.regular,
        linkedMemberId: memberId,
      );
      await profileBox.put(partnerId, updated);

      if (!context.mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const PartnerDashboardScreen()),
        (route) => false,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not link: $e')));
      }
      setState(() => _isLinking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios, color: Colors.black87), onPressed: () => Navigator.of(context).pop()),
        title: const Text('Link with your Member', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0),
              child: Text(
                'Scan the QR code on your partner\'s phone to start your journey together.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ),
            _buildQrView(context),
            _buildCameraControls(),
            _buildDivider(),
            _buildCodeInputSection(),
            const SizedBox(height: 24),
            _buildConnectButton(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildQrView(BuildContext context) {
    return Container(
        width: 280, height: 280,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20)],
        ),
        child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: MobileScanner(
                controller: controller,
                onDetect: (capture) {
                  final List<Barcode> barcodes = capture.barcodes;
                  if (barcodes.isNotEmpty) {
                    final String code = barcodes.first.rawValue ?? '';
                    if (code.isNotEmpty) {
                      _onScanSuccess(context, code);
                    }
                  }
                },
            ),
        ),
    );
  }

  Widget _buildCameraControls() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
           CircleAvatar(radius: 28, backgroundColor: Colors.black.withOpacity(0.1), child: IconButton(icon: const Icon(Icons.image, color: primaryColor), onPressed: () {})),
           const SizedBox(width: 24),
           CircleAvatar(radius: 36, backgroundColor: primaryColor, child: IconButton(icon: const Icon(Icons.photo_camera, color: Colors.white, size: 32), onPressed: () {})),
           const SizedBox(width: 24),
           CircleAvatar(radius: 28, backgroundColor: Colors.black.withOpacity(0.1), child: IconButton(icon: const Icon(Icons.flash_on, color: primaryColor), onPressed: () => controller.toggleTorch())),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return const Row(children: [Expanded(child: Divider()), Padding(padding: EdgeInsets.symmetric(horizontal: 8.0), child: Text('OR', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold))), Expanded(child: Divider())]);
  }

  Widget _buildCodeInputSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Invite Code', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          const Text('Scan the QR above, or paste the full code your partner copied.', style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 8),
          TextField(
            controller: _codeController,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5),
            decoration: InputDecoration(
              hintText: 'Paste full code here',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200)),
              suffixIcon: const Icon(Icons.keyboard, color: Colors.grey, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectButton() {
    return Column(
      children: [
        ElevatedButton.icon(
          onPressed: _isLinking ? null : () => _onScanSuccess(context, _codeController.text.trim()),
          icon: const Icon(Icons.link, color: Colors.white),
          label: const Text('Connect Now', style: TextStyle(fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 56),
            shape: const StadiumBorder(),
             shadowColor: primaryColor.withOpacity(0.4),
             elevation: 10,
          ),
        ),
        TextButton(onPressed: (){}, child: const Text("Can't find the code? Ask your partner", style: TextStyle(color: Colors.grey, fontSize: 12, decoration: TextDecoration.underline))),
      ],
    );
  }

  @override
  void dispose() {
    controller.dispose();
    _codeController.dispose();
    super.dispose();
  }
}
