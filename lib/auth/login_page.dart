import 'package:email_validator/email_validator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:autitrustapp/auth/auth_cubit.dart';
import 'package:autitrustapp/auth/auth_state.dart';
import 'package:autitrustapp/core/themes/theme_cubit.dart';
import 'package:autitrustapp/storage/remember_me_prefs.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = false;

  final Color midBlue = const Color(0xFF007CC2);
  final Color deepBlue = const Color(0xFF0031BD);

  @override
  void initState() {
    super.initState();
    _loadRememberMe();
  }

  Future<void> _loadRememberMe() async {
    final data = await RememberMePrefs.load();
    if (!mounted) return;

    setState(() {
      _rememberMe = data.remember;
      if (data.remember && data.email.isNotEmpty) {
        _emailController.text = data.email;
      }
    });
  }

  Future<void> _persistRememberMe() async {
    await RememberMePrefs.save(
      remember: _rememberMe,
      email: _emailController.text.trim(),
    );
  }

  Future<void> _showForgotPasswordDialog() async {
    final resetEmailController = TextEditingController(
      text: _emailController.text.trim(),
    );

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        bool isSending = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 22),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.22),
                      blurRadius: 28,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [midBlue, deepBlue],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              height: 64,
                              width: 64,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.16),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.30),
                                ),
                              ),
                              child: const Icon(
                                Icons.lock_reset_rounded,
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              "Reset Password",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 23,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "Enter your email and we will send you a reset link.",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.82),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
                        child: Column(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0F4F8),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: TextField(
                                controller: resetEmailController,
                                keyboardType: TextInputType.emailAddress,
                                enabled: !isSending,
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                                decoration: InputDecoration(
                                  hintText: "Email Address",
                                  hintStyle: TextStyle(
                                    color: Colors.black.withOpacity(0.30),
                                    fontSize: 14,
                                  ),
                                  prefixIcon: Icon(
                                    Icons.alternate_email_rounded,
                                    color: midBlue,
                                    size: 20,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 17,
                                    horizontal: 14,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: isSending
                                        ? null
                                        : () {
                                      Navigator.pop(dialogContext);
                                    },
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(52),
                                      side: BorderSide(
                                        color: Colors.grey.withOpacity(0.35),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    child: const Text(
                                      "Cancel",
                                      style: TextStyle(
                                        color: Colors.black87,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(width: 12),

                                Expanded(
                                  child: Container(
                                    height: 52,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      gradient: LinearGradient(
                                        colors: [midBlue, deepBlue],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: midBlue.withOpacity(0.25),
                                          blurRadius: 10,
                                          offset: const Offset(0, 5),
                                        ),
                                      ],
                                    ),
                                    child: ElevatedButton(
                                      onPressed: isSending
                                          ? null
                                          : () async {
                                        final email =
                                        resetEmailController.text
                                            .trim();

                                        if (email.isEmpty) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                "Please enter your email",
                                              ),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                          return;
                                        }

                                        if (!EmailValidator.validate(
                                          email,
                                        )) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                "Please enter a valid email",
                                              ),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                          return;
                                        }

                                        try {
                                          setDialogState(
                                                () => isSending = true,
                                          );

                                          await FirebaseAuth.instance
                                              .sendPasswordResetEmail(
                                            email: email,
                                          );

                                          if (!context.mounted) return;

                                          Navigator.pop(dialogContext);

                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                "Password reset link sent. Please check your email.",
                                              ),
                                              backgroundColor:
                                              Colors.green,
                                            ),
                                          );
                                        } on FirebaseAuthException catch (e) {
                                          if (!context.mounted) return;

                                          String message =
                                              "Something went wrong";

                                          if (e.code ==
                                              "user-not-found") {
                                            message =
                                            "No account found with this email";
                                          } else if (e.code ==
                                              "invalid-email") {
                                            message =
                                            "Invalid email address";
                                          } else if (e.code ==
                                              "too-many-requests") {
                                            message =
                                            "Too many requests. Please try again later";
                                          } else {
                                            message =
                                                e.message ?? message;
                                          }

                                          setDialogState(
                                                () => isSending = false,
                                          );

                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(message),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                        } catch (_) {
                                          if (!context.mounted) return;

                                          setDialogState(
                                                () => isSending = false,
                                          );

                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                "Unable to send reset link. Please try again.",
                                              ),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                        }
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        disabledBackgroundColor:
                                        Colors.transparent,
                                        shadowColor: Colors.transparent,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(16),
                                        ),
                                      ),
                                      child: isSending
                                          ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                          : const Text(
                                        "Send Link",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    resetEmailController.dispose();
  }

  @override
  void dispose() {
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
      resizeToAvoidBottomInset: true,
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

          Positioned(
            bottom: -120,
            right: -70,
            child: CircleAvatar(
              radius: 170,
              backgroundColor: Colors.white.withOpacity(0.04),
            ),
          ),

          BlocConsumer<AuthCubit, AuthState>(
            listener: (context, state) async {
              if (state is AuthSuccess) {
                await _persistRememberMe();
                await context.read<ThemeCubit>().loadThemeForCurrentUser();

                if (!context.mounted) return;

                if (state.role == "doctor") {
                  context.go('/doctor-shell');
                } else {
                  context.go('/parent-shell');
                }
              } else if (state is AuthFailure) {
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
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isSmallScreen = constraints.maxWidth < 380;

                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: IntrinsicHeight(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildHeader(isSmallScreen),

                              SizedBox(height: isSmallScreen ? 8 : 12),

                              Padding(
                                padding:
                                const EdgeInsets.symmetric(horizontal: 20),
                                child: Stack(
                                  children: [
                                    Positioned.fill(
                                      child: Container(
                                        margin: const EdgeInsets.only(top: 40),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                          BorderRadius.circular(40),
                                          boxShadow: [
                                            BoxShadow(
                                              color:
                                              Colors.black.withOpacity(0.20),
                                              blurRadius: 30,
                                              offset: const Offset(0, 15),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),

                                    ClipPath(
                                      clipper: ElegantWaveClipper(),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                          BorderRadius.circular(40),
                                        ),
                                        padding: EdgeInsets.fromLTRB(
                                          isSmallScreen ? 18 : 22,
                                          isSmallScreen ? 96 : 108,
                                          isSmallScreen ? 18 : 22,
                                          isSmallScreen ? 24 : 28,
                                        ),
                                        child: Form(
                                          key: _formKey,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              _buildModernField(
                                                controller: _emailController,
                                                hint: "Email Address",
                                                icon: Icons
                                                    .alternate_email_rounded,
                                                validator: (value) {
                                                  if (value == null ||
                                                      value.isEmpty) {
                                                    return "Email is required";
                                                  }

                                                  if (!EmailValidator.validate(
                                                    value.trim(),
                                                  )) {
                                                    return "Invalid email format";
                                                  }

                                                  return null;
                                                },
                                                onChanged: (val) async {
                                                  if (_rememberMe) {
                                                    await RememberMePrefs.save(
                                                      remember: true,
                                                      email: val.trim(),
                                                    );
                                                  }
                                                },
                                              ),

                                              const SizedBox(height: 14),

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

                                              const SizedBox(height: 12),

                                              _buildOptionsRow(),

                                              const SizedBox(height: 24),

                                              _buildLoginButton(isLoading),

                                              const SizedBox(height: 16),

                                              _buildSignupLink(),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isSmallScreen) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          FittedBox(
            child: Text(
              "Welcome Back",
              style: TextStyle(
                fontSize: isSmallScreen ? 40 : 46,
                color: Colors.white,
                fontWeight: FontWeight.w900,
                letterSpacing: -1,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Login to continue",
            style: TextStyle(
              color: Colors.white.withOpacity(0.75),
              fontSize: isSmallScreen ? 14 : 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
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
    void Function(String)? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4F8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        validator: validator,
        onChanged: onChanged,
        style: const TextStyle(
          color: Colors.black87,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        cursorColor: Colors.black87,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: Colors.black.withOpacity(0.30),
            fontSize: 14,
          ),
          prefixIcon: Icon(
            icon,
            color: midBlue,
            size: 20,
          ),
          suffixIcon: isPassword
              ? IconButton(
            icon: Icon(
              obscure ? Icons.visibility_off : Icons.visibility,
              color: Colors.grey,
              size: 18,
            ),
            onPressed: onToggle,
          )
              : null,
          border: InputBorder.none,
          errorMaxLines: 2,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 17,
            horizontal: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildOptionsRow() {
    return Row(
      children: [
        Expanded(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: _rememberMe,
                activeColor: midBlue,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                onChanged: (value) async {
                  final next = value ?? false;
                  setState(() => _rememberMe = next);

                  if (!next) {
                    await RememberMePrefs.clear();
                  } else {
                    await RememberMePrefs.save(
                      remember: true,
                      email: _emailController.text.trim(),
                    );
                  }
                },
              ),
              const SizedBox(width: 2),
              const Flexible(
                child: Text(
                  "Remember Me",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 18),

        Flexible(
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _showForgotPasswordDialog,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                "Forgot Password?",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: midBlue,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoginButton(bool isLoading) {
    return Container(
      width: double.infinity,
      height: 58,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(colors: [midBlue, deepBlue]),
        boxShadow: [
          BoxShadow(
            color: midBlue.withOpacity(0.30),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: isLoading
            ? null
            : () {
          if (_formKey.currentState!.validate()) {
            context.read<AuthCubit>().login(
              _emailController.text.trim(),
              _passwordController.text.trim(),
              _rememberMe,
            );
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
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
          "LOGIN",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildSignupLink() {
    return GestureDetector(
      onTap: () => context.push('/signup'),
      child: FittedBox(
        child: RichText(
          text: TextSpan(
            text: "Don’t have an account? ",
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 14,
            ),
            children: [
              TextSpan(
                text: "Sign Up",
                style: TextStyle(
                  color: midBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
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