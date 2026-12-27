import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:split_wise/auth_services.dart';
import 'package:split_wise/firebase/activity_service.dart';
import 'package:split_wise/firebase/expense_service.dart';
import 'package:split_wise/firebase/group_service.dart';
import 'package:split_wise/screens/google_sign_in_screen.dart';
import 'package:split_wise/screens/home_screen.dart';
import 'package:split_wise/services/ad_manager.dart';
import 'package:split_wise/services/app_config_service.dart';
import 'package:split_wise/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Production Error Handlers
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('Global Flutter error caught: ${details.exception}');
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('Global Platform error caught: $error');
    return true;
  };

  await Firebase.initializeApp();
  await AppConfigService.instance.loadConfig();
  await AdManager.instance.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthService(),
        ),
        Provider<ExpenseService>(
          create: (_) => ExpenseService(),
        ),
        Provider<GroupService>(
          create: (_) => GroupService(),
        ),
        Provider<ActivityService>(
          create: (_) => ActivityService(),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SplitWise',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: StreamBuilder<User?>(
        stream: Provider.of<AuthService>(context, listen: false).authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.active) {
            return snapshot.hasData ? const HomeScreen() : const GoogleSignInScreen();
          }
          return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primary)));
        },
      ),
    );
  }
}
