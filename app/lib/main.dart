import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'emulator_config.dart';
import 'firebase_options.dart';
import 'l10n/lang.dart';
import 'repositories/auth_repository.dart';
import 'repositories/booking_repository.dart';
import 'repositories/catalog_repository.dart';
import 'repositories/garage_repository.dart';
import 'repositories/local_repository.dart';
import 'repositories/notification_repository.dart';
import 'repositories/order_repository.dart';
import 'repositories/settings_repository.dart';
import 'screens/home_shell.dart';
import 'screens/s01_login_screen.dart';
import 'session.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/booking_view_model.dart';
import 'viewmodels/cart_view_model.dart';
import 'viewmodels/catalog_view_model.dart';
import 'viewmodels/garage_view_model.dart';
import 'viewmodels/language_view_model.dart';
import 'viewmodels/reminder_view_model.dart';
import 'viewmodels/theme_view_model.dart';
import 'widgets/states.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: useEmulator ? demoOptions : DefaultFirebaseOptions.currentPlatform,
  );
  if (useEmulator) await connectEmulators();
  // Offline cache (NFR-01, NFR-02). On Android it is on by default; set it explicitly.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  await initLocale();
  runApp(GarageShareApp(
    authRepository: FirebaseAuthRepository(),
    db: FirebaseFirestore.instance,
    notifications: LocalNotificationRepository(),
  ));
}

/// Applies the saved language (English by default) and its number and date formats.
Future<void> initLocale() => LanguageViewModel.applySaved(SettingsRepository());

class GarageShareApp extends StatelessWidget {
  const GarageShareApp({
    super.key,
    required this.authRepository,
    required this.db,
    required this.notifications,
  });
  final AuthRepository authRepository;
  final FirebaseFirestore db;
  final NotificationRepository notifications;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: db),
        Provider.value(value: notifications),
        ChangeNotifierProvider(create: (_) => AuthViewModel(authRepository)),
        ChangeNotifierProvider(create: (_) => ThemeViewModel(SettingsRepository())..load()),
        ChangeNotifierProvider(create: (_) => LanguageViewModel(SettingsRepository())),
      ],
      child: const AuthGate(),
    );
  }
}

const _seed = Color(0xFF1B6E5A);

/// MaterialApp with light and dark themes; the mode comes from ThemeViewModel.
class _AppFrame extends StatelessWidget {
  const _AppFrame(this.home);
  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(
    // A new key rebuilds every screen when the language changes.
    key: ValueKey(context.watch<LanguageViewModel>().language),
    title: 'GarageShare',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: .fromSeed(seedColor: _seed)),
    darkTheme: ThemeData(colorScheme: .fromSeed(seedColor: _seed, brightness: Brightness.dark)),
    themeMode: context.watch<ThemeViewModel>().mode,
    locale: Locale(Lang.current.name),
    supportedLocales: const [Locale('en'), Locale('sl')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: home,
  );
}

Widget _materialApp(Widget home) => _AppFrame(home);

/// Shows S-01 when signed out, otherwise the app with per-user view models.
/// The per-user providers sit above MaterialApp so every pushed route can read them.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final db = context.read<FirebaseFirestore>();
    final notifications = context.read<NotificationRepository>();
    return StreamBuilder<String?>(
      stream: context.read<AuthViewModel>().uidChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return _materialApp(const Scaffold(body: LoadingView()));
        }
        final uid = snap.data;
        if (uid == null) return _materialApp(const LoginScreen());
        return MultiProvider(
          key: ValueKey(uid),
          providers: [
            Provider.value(value: Session(uid)),
            ChangeNotifierProvider(create: (_) => CatalogViewModel(CatalogRepository(db))..load()),
            ChangeNotifierProvider(
              create: (_) => GarageViewModel(
                GarageRepository(uid, db),
                OrderRepository(uid, db),
                LocalRepository(uid),
              ),
            ),
            ChangeNotifierProvider(create: (_) => BookingViewModel(BookingRepository(uid, db))),
            ChangeNotifierProvider(
              create: (_) => ReminderViewModel(LocalRepository(uid), notifications),
            ),
            ChangeNotifierProvider(
              create: (_) => CartViewModel(LocalRepository(uid), OrderRepository(uid, db)),
            ),
          ],
          child: _materialApp(const HomeShell()),
        );
      },
    );
  }
}
