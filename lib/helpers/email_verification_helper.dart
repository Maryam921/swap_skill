import 'package:flutter/material.dart';

class EmailValidator {

  // List of common fake/temporary email domains to block
  static const List<String> blockedDomains = [
    'tempmail.com',
    'guerrillamail.com',
    'mailinator.com',
    '10minutemail.com',
    'throwaway.email',
    'temp-mail.org',
    'fakeinbox.com',
    'trashmail.com',
    'maildrop.cc',
    'yopmail.com',
    'getnada.com',
    'mohmal.com',
    'test.com',
    'fake.com',
    'notreal.com',
    'example.com',
  ];

  // Validate email format
  static bool isValidFormat(String email) {
    final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'
    );
    return emailRegex.hasMatch(email);
  }

  // Check if email domain is blocked
  static bool isBlockedDomain(String email) {
    final domain = email.split('@').last.toLowerCase();
    return blockedDomains.contains(domain);
  }

  // Check if email looks suspicious
  static bool isSuspicious(String email) {
    email = email.toLowerCase();

    // Check for suspicious patterns
    if (email.contains('fake') ||
        email.contains('test') ||
        email.contains('temp') ||
        email.contains('spam') ||
        email.contains('trash')) {
      return true;
    }

    // Check for too many numbers (like test123456@gmail.com)
    final numberCount = email.replaceAll(RegExp(r'[^0-9]'), '').length;
    if (numberCount > 8) {
      return true;
    }

    return false;
  }

  // Validate email with all checks
  static String? validateEmail(String email) {
    email = email.trim();

    if (email.isEmpty) {
      return 'Email is required';
    }

    if (!isValidFormat(email)) {
      return 'Please enter a valid email address';
    }

    if (isBlockedDomain(email)) {
      return 'Temporary email addresses are not allowed';
    }

    if (isSuspicious(email)) {
      return 'This email looks suspicious. Please use a real email address';
    }

    return null; // Email is valid
  }

  // Show warning dialog for suspicious emails
  static Future<bool> showSuspiciousEmailWarning(BuildContext context, String email) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.orange),
            SizedBox(width: 10),
            Text('Verify Email Address'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You entered:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                email,
                style: TextStyle(
                  fontFamily: 'monospace',
                  color: Colors.blue.shade700,
                ),
              ),
            ),
            SizedBox(height: 16),
            Text(
              '⚠️ Important: You will need to verify this email to use all features.',
              style: TextStyle(color: Colors.orange.shade700),
            ),
            SizedBox(height: 12),
            Text(
              'Make sure this email is correct and you can access it.',
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Change Email'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('This is Correct'),
          ),
        ],
      ),
    ) ?? false;
  }
}

// ============================================
// EXAMPLE USAGE IN SIGNUP PAGE
// ============================================

class ImprovedSignUpValidation {

  static Future<String?> validateEmailBeforeSignup(
      BuildContext context,
      String email
      ) async {
    // 1. Check basic validation
    final validationError = EmailValidator.validateEmail(email);
    if (validationError != null) {
      return validationError;
    }

    // 2. Show confirmation for suspicious but not blocked emails
    if (EmailValidator.isSuspicious(email)) {
      final confirmed = await EmailValidator.showSuspiciousEmailWarning(
          context,
          email
      );

      if (!confirmed) {
        return 'Please use your real email address';
      }
    }

    return null; // Email is valid and confirmed
  }
}

// ============================================
// TextField with real-time email validation
// ============================================

class EmailTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hint;

  const EmailTextField({
    required this.controller,
    required this.label,
    required this.hint,
  });

  @override
  _EmailTextFieldState createState() => _EmailTextFieldState();
}

class _EmailTextFieldState extends State<EmailTextField> {
  String? _errorText;

  void _validateEmail(String value) {
    setState(() {
      if (value.isEmpty) {
        _errorText = null;
        return;
      }

      if (!EmailValidator.isValidFormat(value)) {
        _errorText = 'Invalid email format';
      } else if (EmailValidator.isBlockedDomain(value)) {
        _errorText = 'Temporary emails not allowed';
      } else if (EmailValidator.isSuspicious(value)) {
        _errorText = 'This email looks suspicious';
      } else {
        _errorText = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        SizedBox(height: 8),
        TextField(
          controller: widget.controller,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          onChanged: _validateEmail,
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: Icon(
              Icons.email,
              color: _errorText != null ? Colors.red : Colors.grey,
            ),
            errorText: _errorText,
            suffixIcon: _errorText == null && widget.controller.text.isNotEmpty
                ? Icon(Icons.check_circle, color: Colors.green)
                : null,
          ),
        ),
        if (_errorText != null)
          Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              '💡 Tip: Use Gmail, Yahoo, Outlook, or your school/work email',
              style: TextStyle(
                fontSize: 12,
                color: Colors.blue.shade700,
              ),
            ),
          ),
        SizedBox(height: 16),
      ],
    );
  }
}