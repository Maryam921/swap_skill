import 'package:flutter/material.dart';
import 'main.dart'; // For AppTheme
import 'skillswap_page.dart'; // For navigation

// This page is a generic landing/welcome page shown immediately after login/signup
class AuthenticatedPage extends StatelessWidget {
  final String name;

  const AuthenticatedPage({super.key, required this.name});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false, // Prevents back button to login/signup
        title: const Text("Welcome!"),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              CircleAvatar(
                radius: 60,
                backgroundColor: AppTheme.secondaryAccent.withOpacity(0.1),
                child: const Icon(Icons.handshake_rounded, size: 70, color: AppTheme.secondaryAccent),
              ),
              const SizedBox(height: 30),
              Text(
                "Welcome, ${name}!", // Dynamic name display
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryDark,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 15),
              // The custom professional welcome message
              const Text(
                "Welcome to the Skill Swap App! Explore skills and help others to learn new skills, making the world a better place through knowledge sharing.",
                style: TextStyle(
                  fontSize: 18,
                  color: AppTheme.darkText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 60),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    // Navigate to the main SkillSwap page
                    AppTheme.navigateAndReplace(context, const SkillSwapPage());
                  },
                  icon: const Icon(Icons.explore_rounded, color: AppTheme.pureWhite),
                  label: const Text("Explore Skills Hub", style: TextStyle(color: AppTheme.pureWhite)),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    backgroundColor: AppTheme.highlightViolet, // Use a distinguishing color
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}