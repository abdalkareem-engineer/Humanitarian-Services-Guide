import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'l10n/app_localizations.dart';
import 'app_locale.dart';
import 'services/local_cache_service.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/home/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // This is what actually implements the "offline queue" for
  // addService()/submitReport(): with persistence on, a write made
  // while offline is cached locally, the call still resolves
  // successfully from the app's point of view, and the SDK
  // automatically re-sends it the moment connectivity returns — no
  // custom queue needed. Enabled by default on Android/iOS already;
  // web needs it turned on explicitly.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
  );

  await LocalCacheService.init();
  runApp(const MyApp());
}

/// Live stream of whether the *currently signed-in* user has
/// `role: 'admin'` on their `users/{uid}` document. Re-subscribes
/// automatically on sign-in/out (via authStateChanges), and updates
/// instantly if an admin's role is ever changed while they're using
/// the app — unlike a one-time Future check, which would need the app
/// restarted to notice.
Stream<bool> _isAdminStream() {
  return FirebaseAuth.instance.authStateChanges().asyncExpand((user) {
    if (user == null) return Stream.value(false);
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .map((doc) => doc.data()?['role'] == 'admin');
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuilds MaterialApp whenever appLocaleNotifier changes — e.g.
    // when LanguageToggleButton is tapped anywhere in the app — so the
    // language (and RTL/LTR direction) updates instantly app-wide.
    //
    // The admin-status StreamProvider wraps MaterialApp itself (not
    // just its `home`), so it sits *above* the Navigator rather than
    // inside one specific route. That matters: any screen reached via
    // Navigator.push (e.g. AddServiceScreen, ReportScreen) becomes a
    // sibling of `home`'s content within the Navigator, not a
    // descendant of it — so a provider placed inside `home` is
    // invisible to pushed routes and throws ProviderNotFoundException.
    // Wrapping MaterialApp instead makes it visible everywhere.
    return StreamProvider<bool>(
      create: (_) => _isAdminStream(),
      initialData: false,
      child: ValueListenableBuilder<Locale>(
        valueListenable: appLocaleNotifier,
        builder: (context, locale, _) {
          return MaterialApp(
            title: 'HSG',
            debugShowCheckedModeBanner: false,

            theme: ThemeData(
              useMaterial3: true,
              colorSchemeSeed: const Color(0xFF1565C0),
              scaffoldBackgroundColor: const Color(0xFFF5F7FA),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF1565C0),
                foregroundColor: Colors.white,
                elevation: 0,
                centerTitle: true,
              ),
            ),

            // Localization setup
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('ar'), // Arabic
              Locale('en'), // English
            ],
            locale: locale,

            home: const AuthGate(),
          );
        },
      ),
    );
  }
}

/// Decides which screen to show based on the current Firebase auth
/// state: [AuthScreen] when signed out, [MainShell] when signed in.
///
/// Listening to `authStateChanges` (rather than checking once) means
/// the app reacts automatically to sign-in, sign-up, and sign-out —
/// no manual navigation calls needed anywhere else in the app.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          return const MainShell();
        }

        return const AuthScreen();
      },
    );
  }
}