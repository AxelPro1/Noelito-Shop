import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/supabase_config.dart';
import 'core/theme/app_tokens.dart';
import 'features/auth/presentation/welcome_entry_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTokens.obsidianCanvas,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
    debugPrint('[NOELITO SUPABASE] Conectado a: ${SupabaseConfig.url}');
  }

  runApp(const NoelitoShopApp());
}

class NoelitoShopApp extends StatelessWidget {
  const NoelitoShopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Noelito Shop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppTokens.obsidianCanvas,
        colorScheme: const ColorScheme.dark(
          primary: AppTokens.voltAccent,
          secondary: AppTokens.oliveAccent,
          surface: AppTokens.cardSurface,
        ),
        useMaterial3: true,
      ),
      home: const WelcomeEntryScreen(),
    );
  }
}
