import 'package:flutter/material.dart';
import 'main.dart';
import 'login_page.dart';
import 'signup_page.dart';
import 'skillswap_page.dart'; // Used for the Guest button

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  // Added emojis for visual appeal
  static const List<String> featuredSkills = ['Guitar 🎸', 'Cooking 🍳', 'Coding 💻', 'Yoga 🧘', 'Web Design 🌐'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: <Widget>[
            // --- Engaging Header Section ---
            Container(
              padding: const EdgeInsets.fromLTRB(20, 80, 20, 40),
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppTheme.primaryDark,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Logo/Placeholder (Using icon as fallback)
                  Container(
                    height: 100,
                    width: 100,
                    decoration: BoxDecoration(
                      color: AppTheme.highlightViolet.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20.0),
                    ),
                    child: const Icon(
                        Icons.hub_rounded,
                        size: 80,
                        color: AppTheme.highlightViolet
                    ),
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    "SKILL SWAP",
                    style: TextStyle(
                      color: AppTheme.pureWhite,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.0, // Increased letter spacing for impact
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Your local community for learning and teaching.",
                    style: TextStyle(
                      color: AppTheme.subtleLight,
                      fontSize: 18,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

            // --- Content Section ---
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Text(
                    "Join the Skill Exchange Revolution!",
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: AppTheme.primaryDark),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Find neighbors eager to teach you a new skill, or share your own talents to earn a swap credit.",
                    style: TextStyle(fontSize: 16, color: AppTheme.darkText),
                  ),
                  const SizedBox(height: 30),

                  // --- Featured Skills Section ---
                  Text(
                    "🔥 Trending Swaps Nearby",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 20,
                      color: AppTheme.secondaryAccent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Wrap(
                    spacing: 12.0,
                    runSpacing: 12.0,
                    children: featuredSkills.map((skill) => Chip(
                      label: Text(
                        skill,
                        style: const TextStyle(color: AppTheme.pureWhite, fontWeight: FontWeight.w600),
                      ),
                      backgroundColor: AppTheme.highlightViolet,
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                    )).toList(),
                  ),

                  const SizedBox(height: 50),

                  // --- Action Buttons ---
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => AppTheme.navigateTo(context, const SignUpPage()),
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text("Create Account (Sign Up)"),
                    ),
                  ),
                  const SizedBox(height: 15),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => AppTheme.navigateTo(context, const LoginPage()),
                      icon: const Icon(Icons.login),
                      label: const Text("Log In"),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.secondaryAccent,
                        side: const BorderSide(color: AppTheme.secondaryAccent, width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: () => AppTheme.navigateAndReplace(context, const SkillSwapPage()),
                    child: const Center(
                      child: Text("Continue as Guest", style: TextStyle(decoration: TextDecoration.underline)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}