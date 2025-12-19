import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'signup_page.dart';
import 'authenticated_page.dart';
import 'main.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;

  Future<void> _loginUser() async {
    // 1. Validation Check
    if (_emailController.text.trim().isEmpty || _passwordController.text.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please enter both email and password.")),
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      print("🔐 Starting login process..."); // DEBUG

      // 2. Sign in user with Firebase Authentication
      UserCredential userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text);

      print("✅ Firebase Auth successful for: ${userCredential.user!.uid}"); // DEBUG

      String userId = userCredential.user!.uid;
      bool isEmailVerified = userCredential.user!.emailVerified;

      // 3. Fetch user name from Firestore
      print("📖 Fetching user data from Firestore..."); // DEBUG
      DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection("users").doc(userId).get();

      if (!userDoc.exists) {
        print("⚠️ User document not found in Firestore!"); // DEBUG
        throw Exception("User profile not found. Please contact support.");
      }

      String userName = (userDoc.data() as Map<String, dynamic>?)?['name'] ?? 'User';
      print("✅ User name retrieved: $userName"); // DEBUG

      // Update email verification status in Firestore if verified
      if (isEmailVerified) {
        await FirebaseFirestore.instance.collection("users").doc(userId).update({
          "emailVerified": true,
        });
      }

      // 4. Save login state using SharedPreferences
      print("💾 Saving login state..."); // DEBUG
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);
      await prefs.setString('userName', userName);
      await prefs.setString('userId', userId);
      print("✅ Login state saved successfully"); // DEBUG

      if (mounted) {
        // Show email verification warning if not verified
        if (!isEmailVerified) {
          _showVerificationWarning(userName);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Welcome back, $userName!")),
          );
          print("🚀 Navigating to AuthenticatedPage..."); // DEBUG
          AppTheme.navigateAndReplace(context, AuthenticatedPage(name: userName));
          print("✅ Navigation completed"); // DEBUG
        }
      }

    } on FirebaseAuthException catch (e) {
      print("❌ FirebaseAuthException: ${e.code} - ${e.message}"); // DEBUG
      String message = "Login failed. Please check your credentials.";
      if (e.code == 'user-not-found') {
        message = "No user found for that email.";
      } else if (e.code == 'wrong-password') {
        message = "Wrong password provided.";
      } else if (e.code == 'invalid-email') {
        message = "Invalid email format.";
      } else if (e.code == 'invalid-credential') {
        message = "Invalid email or password.";
      } else if (e.code == 'network-request-failed') {
        message = "Network error. Please check your internet connection.";
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (e) {
      print("❌ Unexpected error: $e"); // DEBUG
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showVerificationWarning(String userName) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange),
            SizedBox(width: 10),
            Text("Email Not Verified"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Welcome back, $userName!",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            const Text(
              "Your email address is not verified yet. Please check your inbox for the verification link.",
            ),
            const SizedBox(height: 12),
            const Text(
              "You can still use the app, but some features may be limited.",
              style: TextStyle(fontSize: 12, color: AppTheme.subtleLight),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await FirebaseAuth.instance.currentUser?.sendEmailVerification();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Verification email sent!")),
                  );
                }
              } catch (e) {
                print("Error resending email: $e");
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Please wait before requesting another email.")),
                  );
                }
              }
            },
            child: const Text("Resend Email"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              print("🚀 Navigating to AuthenticatedPage..."); // DEBUG
              AppTheme.navigateAndReplace(context, AuthenticatedPage(name: userName));
              print("✅ Navigation completed"); // DEBUG
            },
            child: const Text("Continue"),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Log In")),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Center(
                child: Icon(Icons.lock_open_rounded, size: 80, color: AppTheme.primaryDark),
              ),
              const SizedBox(height: 30),

              // Email Field
              _buildInputField("Email", "Enter your registered email", _emailController, Icons.email, keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 16),

              // Password Field
              _buildInputField("Password", "Enter your password", _passwordController, Icons.lock, obscureText: true),
              const SizedBox(height: 40),

              // Login Button
              ElevatedButton(
                onPressed: _isLoading ? null : _loginUser,
                child: _isLoading
                    ? const SizedBox(
                  height: 20, width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.pureWhite),
                )
                    : const Text("Log In to Skill Swap"),
              ),
              const SizedBox(height: 20),

              // Sign Up link
              GestureDetector(
                onTap: () => AppTheme.navigateTo(context, const SignUpPage()),
                child: Center(
                  child: Text(
                    "Don't have an account? Sign up here",
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.highlightViolet,
                      decoration: TextDecoration.underline,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Helper Method ---
  Widget _buildInputField(String label, String hint, TextEditingController controller, IconData icon, {TextInputType keyboardType = TextInputType.text, bool obscureText = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.darkText)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppTheme.subtleLight),
          ),
        ),
      ],
    );
  }
}