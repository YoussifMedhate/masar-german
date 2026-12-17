import 'package:material_ui/material_ui.dart';

import 'content_loader.dart';
import 'design.dart';
import 'model.dart';
import 'pages/home_page.dart';
import 'pages/levels_page.dart';
import 'pages/review_page.dart';
import 'notifications.dart';
import 'pages/daily_plan_page.dart';
import 'pages/settings_page.dart';
import 'store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Startup());
}

class Startup extends StatefulWidget {
  const Startup({super.key});

  @override
  State<Startup> createState() => _StartupState();
}

class _StartupState extends State<Startup> {
  late Future<Store> future = _open();

  Future<Store> _open() async {
    final levels = await loadLevels();
    final store = Store(FileStorage(), levels: levels);
    await store.load();
    return store;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Store>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.hasData) return MasarApp(snapshot.data!);
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: masarTheme(Brightness.dark),
        home: Scaffold(
          backgroundColor: ink,
          body: Center(
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.route_rounded, size: 58, color: mint),
                  const SizedBox(height: 14),
                  const Text(
                    'مسار ألماني',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (snapshot.hasError) ...[
                    const Text(
                      'مقدرناش نفتح ملف تقدمك.',
                      style: TextStyle(color: Colors.white),
                    ),
                    TextButton(
                      onPressed: () => setState(() => future = _open()),
                      child: const Text('حاول تاني'),
                    ),
                  ] else
                    const SizedBox.square(
                      dimension: 23,
                      child: CircularProgressIndicator(
                        color: mint,
                        strokeWidth: 2,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class MasarApp extends StatelessWidget {
  const MasarApp(this.store, {super.key});

  final Store store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => MaterialApp(
      title: 'مسار ألماني',
      debugShowCheckedModeBanner: false,
      theme: masarTheme(Brightness.light),
      darkTheme: masarTheme(Brightness.dark),
      themeMode: switch (store.appearance) {
        'dark' => ThemeMode.dark,
        'light' => ThemeMode.light,
        _ => ThemeMode.system,
      },
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: HomeShell(store),
    ),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell(this.store, {super.key});

  final Store store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;

  Store get store => widget.store;

  @override
  void initState() {
    super.initState();
    Reminders.onOpenDailyPlan = _openDailyPlan;
    Reminders.listen();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openFromNotification());
  }

  /// A tap on the daily reminder opens the app on the daily plan.
  Future<void> _openFromNotification() async {
    final target = await Reminders.takeTarget();
    if (target == 'daily_plan') _openDailyPlan();
  }

  void _openDailyPlan() {
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => DailyPlanPage(store)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final due = store.dueCount(store.reviewLessons);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: index,
          children: [
            HomePage(
              store,
              onOpenLevels: () => setState(() => index = 1),
              onOpenLevel: (Level level) => openLevel(context, store, level),
            ),
            LevelsPage(
              store,
              onOpenLevel: (Level level) => openLevel(context, store, level),
            ),
            ReviewPage(store),
            SettingsPage(store),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'الرئيسية',
          ),
          const NavigationDestination(
            icon: Icon(Icons.layers_outlined),
            selectedIcon: Icon(Icons.layers_rounded),
            label: 'المستويات',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: due > 0,
              label: Text('$due'),
              child: const Icon(Icons.style_outlined),
            ),
            selectedIcon: const Icon(Icons.style_rounded),
            label: 'المراجعة',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'الإعدادات',
          ),
        ],
      ),
    );
  }
}
