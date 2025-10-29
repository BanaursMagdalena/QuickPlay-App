import 'package:first_app/screens/add_match_screen';
import 'package:first_app/screens/my_chats.dart';
import 'package:first_app/screens/nearby_matches_map_screen.dart';
import 'package:first_app/screens/participaiting_matches_screen.dart';
import 'package:first_app/screens/welcome_screen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:first_app/screens/login_screen.dart';
import 'package:first_app/screens/home_screen.dart';
import 'package:first_app/screens/my_profile_screen.dart';
import 'package:first_app/screens/give_feedback_screen.dart';
import 'package:first_app/screens/available_matches_screen.dart';
import 'package:first_app/screens/my_matches_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ro', null);

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    print('Firebase already initialized: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      initialRoute: '/',
      routes: {
        '/': (context) => const WelcomeScreen(),
        '/home': (context) => const HomeScreen(),
        '/profile': (context) => MyProfileScreen(),
        '/feedback': (context) => const FeedbackScreen(),
        '/available-matches': (context) => const AvailableMatchesScreen(),
        '/my-matches': (context) => const MyMatchesScreen(),
        '/add_match': (context) => const AddMatchScreen(),
        '/login': (context) => const LoginScreen(),
        '/participating-matches':
            (context) => const ParticipatingMatchesScreen(),
        '/nearby_matches': (context) => const NearbyMatchesMapScreen(),
        '/my-chats': (context) => const MyChatsScreen(),
      },
    );
  }
}
