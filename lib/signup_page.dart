import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_page.dart';
import 'authenticated_page.dart';
import 'main.dart';
// Import the email validator helper
import 'helpers/email_verification_helper.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _teachSkillController = TextEditingController();
  final TextEditingController _learnSkillController = TextEditingController();

  bool _isLoading = false;
  String? _emailError;

  // Real-time email validation
  void _validateEmailField(String value) {
    setState(() {
      if (value.isEmpty) {
        _emailError = null;
        return;
      }

      if (!EmailValidator.isValidFormat(value)) {
        _emailError = 'Invalid email format';
      } else if (EmailValidator.isBlockedDomain(value)) {
        _emailError = '❌ Temporary emails not allowed';
      } else if (EmailValidator.isSuspicious(value)) {
        _emailError = '⚠️ This email looks suspicious';
      } else {
        _emailError = null;
      }
    });
  }

  Future<void> _signUpUser() async {
    // 1. Basic Validation Check
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty ||
        _nameController.text.trim().isEmpty ||
        _locationController.text.trim().isEmpty ||
        _teachSkillController.text.trim().isEmpty ||
        _learnSkillController.text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please fill all fields.")),
        );
      }
      return;
    }

    // 2. Validate Email Before Proceeding
    final emailValidation = await ImprovedSignUpValidation.validateEmailBeforeSignup(
      context,
      _emailController.text.trim(),
    );

    if (emailValidation != null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(emailValidation),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      print("📝 Starting signup process..."); // DEBUG

      // 3. Create user with Firebase Authentication
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text);

      String userId = userCredential.user!.uid;
      String userName = _nameController.text.trim();
      String userEmail = _emailController.text.trim();

      print("✅ Firebase Auth created user: $userId"); // DEBUG

      // 4. Send email verification
      await userCredential.user!.sendEmailVerification();
      print("📧 Verification email sent to $userEmail"); // DEBUG

      // 5. Save user info to Firestore with ALL required fields
      print("💾 Saving user data to Firestore..."); // DEBUG
      await FirebaseFirestore.instance
          .collection("users")
          .doc(userId)
          .set({
        "uid": userId,
        "name": userName,
        "email": userEmail,
        "location": _locationController.text.trim(),
        "teachSkill": _teachSkillController.text.trim(),
        "learnSkill": _learnSkillController.text.trim(),
        "emailVerified": false,
        "createdAt": FieldValue.serverTimestamp(),
      });

      print("✅ User data saved successfully!"); // DEBUG

      // 6. Save login state using SharedPreferences
      print("💾 Saving login state..."); // DEBUG
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);
      await prefs.setString('userName', userName);
      await prefs.setString('userId', userId);
      print("✅ Login state saved"); // DEBUG

      if (mounted) {
        // Show success dialog with verification instructions
        _showVerificationDialog(userName, userEmail);
      }

    } on FirebaseAuthException catch (e) {
      print("❌ FirebaseAuthException: ${e.code} - ${e.message}"); // DEBUG
      String message = "Something went wrong.";
      if (e.code == 'email-already-in-use') {
        message = "This email is already registered. Try logging in instead.";
      } else if (e.code == 'weak-password') {
        message = "Password should be at least 6 characters.";
      } else if (e.code == 'invalid-email') {
        message = "Please enter a valid email address.";
      } else if (e.code == 'network-request-failed') {
        message = "Network error. Please check your internet connection.";
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print("❌ Unexpected error: $e"); // DEBUG
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showVerificationDialog(String userName, String userEmail) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.mark_email_read, color: AppTheme.secondaryAccent),
            SizedBox(width: 10),
            Text("Verify Your Email"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Welcome, $userName! 🎉",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Text(
              "We've sent a verification link to:",
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                userEmail,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              "Please check your inbox (and spam folder) and click the link to verify your account.",
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, size: 18, color: Colors.orange),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "You can browse the app, but need to verify to create swaps and chat.",
                      style: TextStyle(fontSize: 11, color: Colors.orange),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              // Resend verification email
              try {
                await FirebaseAuth.instance.currentUser?.sendEmailVerification();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Verification email sent again!"),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                print("Error resending email: $e");
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Please wait before requesting another email."),
                      backgroundColor: Colors.orange,
                    ),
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
            child: const Text("Continue to App"),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _locationController.dispose();
    _teachSkillController.dispose();
    _learnSkillController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Create Your Account")),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Center(
                  child: Icon(Icons.person_add_alt_1_rounded,
                      size: 70, color: AppTheme.secondaryAccent),
                ),
                const SizedBox(height: 20),

                // Name Field
                _buildInputField("Full Name", "Enter your name", _nameController, Icons.person),

                // Email Field with Validation
                const Text("Email", style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.darkText)),
                const SizedBox(height: 8),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  onChanged: _validateEmailField,
                  decoration: InputDecoration(
                    hintText: "Enter your email",
                    prefixIcon: Icon(
                      Icons.email,
                      color: _emailError != null ? Colors.red : AppTheme.subtleLight,
                    ),
                    errorText: _emailError,
                    suffixIcon: _emailError == null && _emailController.text.isNotEmpty
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : null,
                  ),
                ),
                if (_emailError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '💡 Tip: Use Gmail, Yahoo, Outlook, or your school/work email',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue.shade700,
                      ),
                    ),
                  ),
                const SizedBox(height: 16),

                // Password Field
                _buildInputField("Password", "Create a strong password", _passwordController, Icons.lock, obscureText: true),

                // Location with Autocomplete
                const Text("Location", style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.darkText)),
                const SizedBox(height: 8),
                Autocomplete<String>(
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    if (textEditingValue.text.isEmpty) {
                      return AppTheme.availableLocations;
                    }
                    return AppTheme.availableLocations.where((String option) {
                      return option.toLowerCase().contains(textEditingValue.text.toLowerCase());
                    });
                  },
                  onSelected: (String selection) {
                    _locationController.text = selection;
                  },
                  fieldViewBuilder: (context, textEditingController, focusNode, onFieldSubmitted) {
                    textEditingController.text = _locationController.text;
                    textEditingController.selection = TextSelection.fromPosition(
                      TextPosition(offset: textEditingController.text.length),
                    );

                    return TextField(
                      controller: textEditingController,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        hintText: "Type or select your city/area",
                        prefixIcon: Icon(Icons.location_on, color: AppTheme.subtleLight),
                        helperText: "💡 You can type your own location",
                        helperStyle: TextStyle(color: AppTheme.highlightViolet),
                      ),
                      onChanged: (value) {
                        _locationController.text = value;
                      },
                    );
                  },
                ),
                const SizedBox(height: 24),

                // Skill to Teach with Autocomplete
                const Text("Skill I Can Teach", style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.darkText)),
                const SizedBox(height: 8),
                Autocomplete<String>(
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    if (textEditingValue.text.isEmpty) {
                      return AppTheme.availableSkills;
                    }
                    return AppTheme.availableSkills.where((String option) {
                      return option.toLowerCase().contains(textEditingValue.text.toLowerCase());
                    });
                  },
                  onSelected: (String selection) {
                    _teachSkillController.text = selection;
                  },
                  fieldViewBuilder: (context, textEditingController, focusNode, onFieldSubmitted) {
                    textEditingController.text = _teachSkillController.text;
                    textEditingController.selection = TextSelection.fromPosition(
                      TextPosition(offset: textEditingController.text.length),
                    );

                    return TextField(
                      controller: textEditingController,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        hintText: "Type or select skill to teach",
                        prefixIcon: Icon(Icons.school, color: AppTheme.subtleLight),
                        helperText: "💡 You can type your own skill",
                        helperStyle: TextStyle(color: AppTheme.highlightViolet),
                      ),
                      onChanged: (value) {
                        _teachSkillController.text = value;
                      },
                    );
                  },
                ),
                const SizedBox(height: 24),

                // Skill to Learn with Autocomplete
                const Text("Skill I Want to Learn", style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.darkText)),
                const SizedBox(height: 8),
                Autocomplete<String>(
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    if (textEditingValue.text.isEmpty) {
                      return AppTheme.availableSkills;
                    }
                    return AppTheme.availableSkills.where((String option) {
                      return option.toLowerCase().contains(textEditingValue.text.toLowerCase());
                    });
                  },
                  onSelected: (String selection) {
                    _learnSkillController.text = selection;
                  },
                  fieldViewBuilder: (context, textEditingController, focusNode, onFieldSubmitted) {
                    textEditingController.text = _learnSkillController.text;
                    textEditingController.selection = TextSelection.fromPosition(
                      TextPosition(offset: textEditingController.text.length),
                    );

                    return TextField(
                      controller: textEditingController,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        hintText: "Type or select skill to learn",
                        prefixIcon: Icon(Icons.lightbulb, color: AppTheme.subtleLight),
                        helperText: "💡 You can type your own skill",
                        helperStyle: TextStyle(color: AppTheme.highlightViolet),
                      ),
                      onChanged: (value) {
                        _learnSkillController.text = value;
                      },
                    );
                  },
                ),
                const SizedBox(height: 40),

                // Sign Up Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (_isLoading || _emailError != null) ? null : _signUpUser,
                    child: _isLoading
                        ? const SizedBox(
                      height: 20, width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.pureWhite),
                    ) : const Text("Sign Up & Find Swaps"),
                  ),
                ),
                const SizedBox(height: 20),

                // Login link
                GestureDetector(
                  onTap: () => AppTheme.navigateTo(context, const LoginPage()),
                  child: Center(
                    child: Text(
                      "Already have an account? Login here",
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
      ),
    );
  }

  // --- Helper Methods ---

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
        const SizedBox(height: 16),
      ],
    );
  }
}