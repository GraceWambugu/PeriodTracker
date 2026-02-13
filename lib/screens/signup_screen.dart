import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:period_tracking/screens/login_screen.dart';
import 'package:period_tracking/screens/onboarding_screen.dart';
import 'package:period_tracking/screens/partner_linking_screen.dart';
import 'package:period_tracking/view_models/auth_view_model.dart';

const Color _blush = Color(0xFFFFF1F2);
const Color _berryPink = Color(0xFFF43F5E);
const Color _softGrey = Color(0xFFE2E8F0);
const Color _darkText = Color(0xFF1F2937);
const Color _placeholderPink = Color(0xFFF472B6);
const Color _slate500 = Color(0xFF64748B);
const Color _rose500 = Color(0xFFF43F5E);
const Color _rose200 = Color(0xFFFDA4AF);

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final AuthViewModel _viewModel = AuthViewModel();

  String _errorMessage = '';
  bool _isLoading = false;
  bool _isPasswordObscured = true;
  bool _isConfirmPasswordObscured = true;
  String _selectedRole = 'Member';

  void _signup() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });
      final result = await _viewModel.signup(
        _nameController.text,
        _emailController.text,
        _passwordController.text,
        _confirmPasswordController.text,
      );
      setState(() => _isLoading = false);

      if (result != null) {
        setState(() => _errorMessage = result);
      } else {
        if (!mounted) return;
        if (_selectedRole == 'Partner') {
          Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const PartnerLinkingScreen()));
        } else {
          Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const OnboardingScreen()));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _blush,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxWidth: 400),
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(40),
                boxShadow: [
                  BoxShadow(
                    color: Colors.pink.withOpacity(0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildAppIcon(),
                    const SizedBox(height: 32),
                    _buildHeader(),
                    const SizedBox(height: 32),
                    _buildRoleSelector(),
                    const SizedBox(height: 24),
                    _buildNameField(),
                    const SizedBox(height: 20),
                    _buildEmailField(),
                    const SizedBox(height: 20),
                    _buildPasswordField(),
                    const SizedBox(height: 20),
                    _buildConfirmPasswordField(),
                    if (_errorMessage.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage,
                        style: GoogleFonts.inter(fontSize: 13, color: _berryPink, fontWeight: FontWeight.w500),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 24),
                    _buildSignupButton(),
                    const SizedBox(height: 32),
                    _buildLoginRedirect(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppIcon() {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: _berryPink,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _rose200.withOpacity(0.8),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: const Icon(Icons.water_drop, color: Colors.white, size: 36),
    );
  }

  Widget _buildHeader() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Join the Journey',
            style: GoogleFonts.inter(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: _darkText,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start tracking your health and wellness with ease.',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: _slate500,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleSelector() {
    return Row(
      children: [
        Expanded(
          child: _buildRoleChip('Member', 'Cycle tracking & insights', Icons.spa_outlined),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildRoleChip('Partner', 'Support your someone', Icons.favorite_border),
        ),
      ],
    );
  }

  Widget _buildRoleChip(String role, String subtitle, IconData icon) {
    final isSelected = _selectedRole == role;
    return GestureDetector(
      onTap: () => setState(() => _selectedRole = role),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? _berryPink : _softGrey,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [BoxShadow(color: _berryPink.withOpacity(0.15), blurRadius: 12, offset: const Offset(0, 4))]
              : null,
        ),
        child: Column(
          children: [
            Icon(icon, size: 24, color: isSelected ? _berryPink : _slate500),
            const SizedBox(height: 6),
            Text(
              'I am $role',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _darkText,
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              subtitle,
              style: GoogleFonts.inter(fontSize: 10, color: _slate500),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            'Full Name',
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: _darkText),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _nameController,
          validator: (v) => (v == null || v.isEmpty) ? 'Enter your name' : null,
          style: GoogleFonts.inter(fontSize: 16, color: _darkText),
          decoration: _inputDecoration(hint: 'Enter your full name'),
        ),
      ],
    );
  }

  Widget _buildEmailField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            'Email Address',
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: _darkText),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          validator: (v) => (v == null || v.isEmpty) ? 'Enter an email' : null,
          style: GoogleFonts.inter(fontSize: 16, color: _darkText),
          decoration: _inputDecoration(hint: 'hello@yourcycle.com'),
        ),
      ],
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            'Password',
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: _darkText),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _passwordController,
          obscureText: _isPasswordObscured,
          validator: (v) => (v == null || v.length < 6) ? 'Enter a password 6+ chars' : null,
          style: GoogleFonts.inter(fontSize: 16, color: _darkText),
          decoration: _inputDecoration(hint: 'Create a password').copyWith(
            suffixIcon: IconButton(
              icon: Icon(
                _isPasswordObscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                size: 22,
                color: _slate500,
              ),
              onPressed: () => setState(() => _isPasswordObscured = !_isPasswordObscured),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            'Confirm Password',
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: _darkText),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _confirmPasswordController,
          obscureText: _isConfirmPasswordObscured,
          validator: (v) => v != _passwordController.text ? 'Passwords do not match' : null,
          style: GoogleFonts.inter(fontSize: 16, color: _darkText),
          decoration: _inputDecoration(hint: 'Confirm your password').copyWith(
            suffixIcon: IconButton(
              icon: Icon(
                _isConfirmPasswordObscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                size: 22,
                color: _slate500,
              ),
              onPressed: () => setState(() => _isConfirmPasswordObscured = !_isConfirmPasswordObscured),
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({required String hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(fontSize: 16, color: _placeholderPink.withOpacity(0.6)),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: _softGrey),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: _softGrey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: _berryPink, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: _berryPink),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: _berryPink, width: 2),
      ),
    );
  }

  Widget _buildSignupButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isLoading ? null : _signup,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            color: _berryPink,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: _rose200.withOpacity(0.6),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(
                    'Create Account',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginRedirect() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Already have an account? ',
          style: GoogleFonts.inter(fontSize: 14, color: _slate500),
        ),
        GestureDetector(
          onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen())),
          child: Text(
            'Login',
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: _rose500),
          ),
        ),
      ],
    );
  }
}
