import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart'; // Ensure this file exists
import 'skillswap_page.dart'; // Final destination
import 'login_page.dart';
import 'signup_page.dart';
import 'home_page.dart'; // The initial unauthenticated page
import 'authenticated_page.dart'; // The welcome page

class AppTheme {
  // App Theme Colors (Using the colors provided in your main.dart snippet)
  static const Color primaryDark = Color(0xFF1B183F);
  static const Color secondaryAccent = Color(0xFF39358A);
  static const Color highlightViolet = Color(0xFF6764C0);
  static const Color subtleLight = Color(0xFFAFAEE6);
  static const Color backgroundLightest = Color(0xFFE6E6FA);
  static const Color pureWhite = Colors.white;
  static const Color darkText = Color(0xFF1A1A1A);

  // Available Skills List
  static const List<String> availableSkills = [
    'Guitar', 'Cooking', 'Coding', 'Yoga', 'Photography', 'Language', 'Web Design', 'Gardening', 'Woodworking', 'Knitting'
  ];

  // Available Locations List
  static const List<String> availableLocations = [
    'New York', 'Los Angeles', 'Chicago', 'Houston', 'Phoenix', 'Philadelphia', 'San Antonio', 'San Diego', 'Dallas', 'San Jose'
  ];


  static void navigateTo(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => page));
  }

  static void navigateAndReplace(BuildContext context, Widget page) {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => page));
  }

  static ThemeData buildAppTheme() {
    return ThemeData(
      primaryColor: primaryDark,
      colorScheme: ColorScheme.fromSwatch(
        primarySwatch: const MaterialColor(
          0xFF1B183F,
          <int, Color>{
            50: Color(0xFFE3E2F0),
            100: Color(0xFFB8B6D8),
            200: Color(0xFF8A88BF),
            300: Color(0xFF5C59A7),
            400: Color(0xFF39358A),
            500: Color(0xFF1B183F),
            600: Color(0xFF181538),
            700: Color(0xFF13112E),
            800: Color(0xFF0F0C25),
            900: Color(0xFF0A081B),
          },
        ),
      ).copyWith(
        secondary: highlightViolet,
      ),
      scaffoldBackgroundColor: backgroundLightest,
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryDark,
        foregroundColor: pureWhite,
        centerTitle: true,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: secondaryAccent,
          foregroundColor: pureWhite,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          elevation: 5,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: secondaryAccent,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: pureWhite.withOpacity(0.9),
        border: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(10.0)),
          borderSide: BorderSide(color: highlightViolet.withOpacity(0.5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(10.0)),
          borderSide: BorderSide(color: subtleLight.withOpacity(0.7)),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10.0)),
          borderSide: const BorderSide(color: secondaryAccent, width: 2.0),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      ),
      useMaterial3: true,
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  Future<bool> _checkLoginStatus() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    final hasAuthUser = FirebaseAuth.instance.currentUser != null;

    return isLoggedIn && hasAuthUser;
  }

  Future<String> _getUserName() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String? storedName = prefs.getString('userName');
    if (storedName != null) return storedName;

    final user = FirebaseAuth.instance.currentUser;
    // Fallback to email prefix or generic name
    return user?.displayName ?? user?.email?.split('@')[0] ?? "User";
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Community Skill Swap',
      theme: AppTheme.buildAppTheme(),
      home: FutureBuilder<bool>(
        future: _checkLoginStatus(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator(color: AppTheme.secondaryAccent)),
            );
          }

          if (snapshot.data == true) {
            // If logged in, fetch the name and go to AuthenticatedPage
            return FutureBuilder<String>(
              future: _getUserName(),
              builder: (context, nameSnapshot) {
                if (nameSnapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(body: Center(child: CircularProgressIndicator()));
                }
                return AuthenticatedPage(name: nameSnapshot.data ?? "User");
              },
            );
          } else {
            return const HomePage();
          }
        },
      ),
    );
  }
}