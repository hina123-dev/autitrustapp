import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:email_validator/email_validator.dart';
import 'package:autitrustapp/auth/auth_state.dart';
import 'package:autitrustapp/auth/auth_cubit.dart';
import 'package:autitrustapp/core/themes/theme_cubit.dart';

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

  bool _obscurePassword = true;
  bool _agreeTerms = false;

  final Color deepBlue = const Color(0xFF0031BD);
  final Color midBlue = const Color(0xFF007CC2);

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validatePassword(String? password) {
    final pass = password ?? "";
    if (pass.isEmpty) return "Password is required";
    if (pass.length < 8) return "Must be at least 8 characters";

    final hasLower = pass.contains(RegExp(r'[a-z]'));
    final hasUpper = pass.contains(RegExp(r'[A-Z]'));
    final hasDigit = pass.contains(RegExp(r'[0-9]'));
    final hasSpecial = pass.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));

    if (!hasLower) return "Need one lowercase letter";
    if (!hasUpper) return "Need one uppercase letter";
    if (!hasDigit) return "Need one number";
    if (!hasSpecial) return "Need one special character";
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [midBlue, deepBlue],
              ),
            ),
          ),
          Positioned(
            top: -100,
            left: -50,
            child: CircleAvatar(
              radius: 150,
              backgroundColor: Colors.white.withOpacity(0.05),
            ),
          ),
          BlocConsumer<AuthCubit, AuthState>(
            listener: (context, state) async {
              // Handle successful signup (profile not yet complete)
              if (state is SignupSuccess) {
                // Navigate to AboutYouScreen, passing uid if needed
                context.go('/aboutme', extra: state.uid);
              }
              // Handle full login success (already has role)
              if (state is AuthSuccess) {
                await context.read<ThemeCubit>().loadThemeForCurrentUser();
                // Add your dashboard navigation here (optional)
              }
              if (state is AuthFailure) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.error),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            builder: (context, state) {
              final isLoading = state is AuthLoading;

              return SafeArea(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    children: [
                      const SizedBox(height: 90),
                      _buildHeader(),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: Container(
                                margin: const EdgeInsets.only(top: 40),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(40),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 30,
                                      offset: const Offset(0, 15),
                                    )
                                  ],
                                ),
                              ),
                            ),
                            ClipPath(
                              clipper: ElegantWaveClipper(),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(40),
                                ),
                                padding:
                                const EdgeInsets.fromLTRB(25, 120, 25, 30),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    children: [
                                      _buildModernField(
                                        controller: _nameController,
                                        hint: "Full Name",
                                        icon: Icons.person_rounded,
                                        validator: (val) => val == null || val
                                            .trim()
                                            .isEmpty
                                            ? "Enter your name"
                                            : null,
                                      ),
                                      const SizedBox(height: 15),
                                      _buildModernField(
                                        controller: _emailController,
                                        hint: "Email Address",
                                        icon: Icons.alternate_email_rounded,
                                        validator: (val) {
                                          if (val == null || val.trim().isEmpty) {
                                            return "Email is required";
                                          }
                                          if (!EmailValidator.validate(
                                              val.trim())) {
                                            return "Invalid email";
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 15),
                                      _buildModernField(
                                        controller: _passwordController,
                                        hint: "Password",
                                        icon: Icons.lock_person_rounded,
                                        isPassword: true,
                                        obscure: _obscurePassword,
                                        onToggle: () => setState(
                                              () => _obscurePassword =
                                          !_obscurePassword,
                                        ),
                                        validator: _validatePassword,
                                      ),
                                      const SizedBox(height: 10),
                                      _buildTerms(),
                                      _buildSignupButton(isLoading),
                                      const SizedBox(height: 15),
                                      _buildLoginLink(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 50),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        const Text(
          "Get Started",
          style: TextStyle(
            fontSize: 48,
            color: Colors.white,
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
          ),
        ),
        Text(
          "Create your account to get started",
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  Widget _buildModernField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    bool obscure = false,
    VoidCallback? onToggle,
    String? Function(String?)? validator,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4F8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        validator: validator,
        style: const TextStyle(
          color: Colors.black87,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        cursorColor: Colors.black87,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: Colors.black.withOpacity(isDark ? 0.45 : 0.30),
            fontSize: 14,
          ),
          prefixIcon: Icon(
            icon,
            color: isDark ? Colors.black87 : midBlue,
            size: 20,
          ),
          suffixIcon: isPassword
              ? IconButton(
            icon: Icon(
              obscure ? Icons.visibility_off : Icons.visibility,
              color: isDark ? Colors.black87 : Colors.grey,
              size: 18,
            ),
            onPressed: onToggle,
          )
              : null,
          border: InputBorder.none,
          contentPadding:
          const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        ),
      ),
    );
  }

  Widget _buildSignupButton(bool isLoading) {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(colors: [midBlue, deepBlue]),
        boxShadow: [
          BoxShadow(
            color: midBlue.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: isLoading
            ? null
            : () {
          if (!_agreeTerms) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Please accept the Terms & Conditions"),
              ),
            );
            return;
          }

          if (_formKey.currentState!.validate()) {
            context.read<AuthCubit>().signup(
              _nameController.text.trim(),
              _emailController.text.trim(),
              _passwordController.text.trim(),
            );
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        child: isLoading
            ? const SizedBox(
          height: 24,
          width: 24,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2,
          ),
        )
            : const Text(
          "Create Account",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildTerms() {
    return Row(
      children: [
        Checkbox(
          value: _agreeTerms,
          activeColor: midBlue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
          ),
          onChanged: (v) => setState(() => _agreeTerms = v ?? false),
        ),
        Text(
          "Accept Terms & Conditions",
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.grey.shade800
                : Colors.grey,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginLink() {
    return GestureDetector(
      onTap: () => context.go('/login'),
      child: RichText(
        text: TextSpan(
          text: "Already have an account? ",
          style: const TextStyle(color: Colors.grey),
          children: [
            TextSpan(
              text: "Sign In",
              style: TextStyle(
                color: midBlue,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ElegantWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, 100);
    path.quadraticBezierTo(size.width * 0.20, 0, size.width * 0.5, 60);
    path.quadraticBezierTo(size.width * 0.80, 120, size.width, 40);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}