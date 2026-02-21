import 'package:day16_shopping/auth/changePassword.dart';
import 'package:day16_shopping/auth/service.dart';
import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import '../.home/_landingPage.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isLogin = true;
  bool loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  final usernameCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();
  final confirmPasswordCtrl = TextEditingController();
  final firstCtrl = TextEditingController();
  final lastCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();

  String? _passwordError;

  void _showConfirmationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: const EdgeInsets.only(top: 24), // Space for the icon
        title: Column(
          children: [
            const Icon(Icons.check_circle_outline,
                color: Colors.green, size: 64),
            const SizedBox(height: 16),
            const Text(
              "Account Created",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
            ),
          ],
        ),
        content: const Text(
          "Your account was created successfully. Keep an eye out for our confirmation SMS!",
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54, fontSize: 16),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          SizedBox(
            width: double.infinity, // Full-width button for a modern feel
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () {
                Navigator.pop(context);
                // Clear fields
                [
                  usernameCtrl,
                  passwordCtrl,
                  confirmPasswordCtrl,
                  firstCtrl,
                  lastCtrl,
                  phoneCtrl
                ].forEach((ctrl) => ctrl.clear());
              },
              child: const Text("GREAT!",
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    setState(() {
      loading = true;
      _passwordError = null;
    });

    // Client-side password match check during signup
    if (!isLogin) {
      if (passwordCtrl.text != confirmPasswordCtrl.text) {
        setState(() {
          _passwordError = "Passwords do not match";
          loading = false;
        });
        return;
      }
      if (passwordCtrl.text.length < 6) {
        setState(() {
          _passwordError = "Password must be at least 6 characters";
          loading = false;
        });
        return;
      }
    }

    final result = isLogin
        ? await login(
            username: usernameCtrl.text.trim(),
            password: passwordCtrl.text,
          )
        : await createAccount(
            username: usernameCtrl.text.trim(),
            password: passwordCtrl.text,
            firstName: firstCtrl.text.trim(),
            lastName: lastCtrl.text.trim(),
      phoneNumber: phoneCtrl.text.trim(),
          );

    setState(() => loading = false);

    if (result["success"]) {
      if (isLogin) {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const Landing()),
          );
        }
      } else {
        setState(() => isLogin = true);
        _showConfirmationDialog();
      }
    } else {
      _showMsg(result["message"] ?? "Something went wrong");
    }
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: NetworkImage(
              'https://images.unsplash.com/photo-1618551763300-dc7eb8ce3560',
            ),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomRight,
              end: Alignment.topLeft,
              colors: [
                Colors.black.withOpacity(0.92),
                Colors.black.withOpacity(0.60),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FadeInUp(
                  duration: const Duration(milliseconds: 800),
                  child: Text(
                    isLogin ? "PickleBall Management" : "Create Account",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                const SizedBox(height: 15),

                // ── Form Fields ── (thinner & compact)
                if (!isLogin) ...[
                  _compactInput(phoneCtrl, "Your Gcash number"),
                  const SizedBox(height: 10),
                  _compactInput(firstCtrl, "First Name"),
                  const SizedBox(height: 10),
                  _compactInput(lastCtrl, "Last Name"),
                  const SizedBox(height: 10),
                ],

                _compactInput(usernameCtrl, "Username"),
                const SizedBox(height: 10),

                _compactPasswordField(passwordCtrl, "Password",
                    isConfirm: false),

                if (!isLogin) ...[
                  const SizedBox(height: 10),
                  _compactPasswordField(confirmPasswordCtrl, "Confirm Password",
                      isConfirm: true),
                  if (_passwordError != null) ...[
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Text(
                        _passwordError!,
                        style: const TextStyle(
                          color: Colors.orangeAccent,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ],

                if (isLogin) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ChangePasswordScreen(),
                          ),
                        );
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        "Forgot password?",
                        style: TextStyle(fontSize: 13.5),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 15),

                _button(isLogin ? "Sign In" : "Create Account"),

                const SizedBox(height: 16),

                Center(
                  child: TextButton(
                    onPressed: () => setState(() => isLogin = !isLogin),
                    child: Text(
                      isLogin
                          ? "Don't have an account? Sign up"
                          : "Already have an account? Sign in",
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _compactInput(TextEditingController ctrl, String hint) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 14),
        filled: true,
        fillColor: Colors.white.withOpacity(0.12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(40),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(40),
          borderSide: BorderSide(color: Colors.white70, width: 1.2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      ),
    );
  }

  Widget _compactPasswordField(TextEditingController ctrl, String hint,
      {required bool isConfirm}) {
    return TextField(
      controller: ctrl,
      obscureText: isConfirm ? _obscureConfirm : _obscurePassword,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 14),
        filled: true,
        fillColor: Colors.white.withOpacity(0.12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(40),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(40),
          borderSide: BorderSide(color: Colors.white70, width: 1.2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        suffixIcon: IconButton(
          icon: Icon(
            (isConfirm ? _obscureConfirm : _obscurePassword)
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
            color: Colors.white60,
            size: 20,
          ),
          onPressed: () {
            setState(() {
              if (isConfirm)
                _obscureConfirm = !_obscureConfirm;
              else
                _obscurePassword = !_obscurePassword;
            });
          },
        ),
      ),
    );
  }

  Widget _button(String text) {
    return InkWell(
      onTap: loading ? null : _submit,
      borderRadius: BorderRadius.circular(15),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 48,
        decoration: BoxDecoration(
          color: loading ? Colors.white70 : Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFF1E3A8A),
                  ),
                )
              : Text(
                  text,
                  style: const TextStyle(
                    color: Color(0xFF1E3A8A),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    usernameCtrl.dispose();
    passwordCtrl.dispose();
    confirmPasswordCtrl.dispose();
    firstCtrl.dispose();
    lastCtrl.dispose();
    phoneCtrl.dispose();
    super.dispose();
  }
}
