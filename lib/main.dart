import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app/theme.dart';
import 'auth/login_screen.dart';
import 'dashboard/dashboard_screen.dart';

final ValueNotifier<ThemeMode> themeNotifier =
ValueNotifier(ThemeMode.dark);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: "https://xchcrnwatevgllezfdpt.supabase.co",
    anonKey: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InhjaGNybndhdGV2Z2xsZXpmZHB0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzM1NTIxNjMsImV4cCI6MjA4OTEyODE2M30.MALmq1TjHQfE32lsWqpditELEzKkrTk_zcVT8zuI2Uo",
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {

    final session = Supabase.instance.client.auth.currentSession;

    return ValueListenableBuilder(
      valueListenable: themeNotifier,
      builder: (context, ThemeMode mode, child) {

        return MaterialApp(
          debugShowCheckedModeBanner: false,

          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,

          themeMode: mode,

          home: session == null
              ? const LoginScreen()
              : const DashboardScreen(),
        );
      },
    );
  }
}