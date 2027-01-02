import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/brand_nav_bar.dart';
import '../widgets/prayer_reminder.dart';
import '../widgets/ui.dart';
import 'church_screen.dart';
import 'dashboard_screen.dart';
import 'edit_profile_screen.dart';
import 'family_screen.dart';
import 'giving_screen.dart';
import 'notes_screen.dart';
import 'notification_settings_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'worship_screen.dart';

/// Main app with bottom navigation and a side menu. Tabs are created on first visit and then kept alive.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  /// Opens the side menu from any screen inside the shell.
  static void openMenu(BuildContext context) => context.findAncestorStateOfType<_HomeShellState>()?._scaffold.currentState?.openDrawer();

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with SingleTickerProviderStateMixin {
  final _scaffold = GlobalKey<ScaffoldState>();
  int _index = 0;
  final _visited = <int>{0};

  /// Inner tab to open per section, and a counter that rebuilds the section when the menu asks for another tab.
  final _initialTabs = <int, int>{};
  final _versions = <int, int>{};

  /// Bottom bar destinations; the index is the section number used by [_open]. The Word (2) is the raised center button.
  static const _destinations = [
    BrandNavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: 'Home'),
    BrandNavItem(icon: Icons.handshake_outlined, selectedIcon: Icons.handshake, label: 'Pledges'),
    BrandNavItem(icon: Icons.menu_book_outlined, selectedIcon: Icons.menu_book, label: 'Word'),
    BrandNavItem(icon: Icons.campaign_outlined, selectedIcon: Icons.campaign, label: 'Church'),
    BrandNavItem(icon: Icons.person_outline, selectedIcon: Icons.person, label: 'Profile'),
  ];

  /// Section numbers an account can open: pledges (1) belong to a member record, so other users do not get them.
  static List<int> _sectionsFor(Account account) => [
        for (var i = 0; i < _destinations.length; i++)
          if (i != 1 || account.isMember) i,
      ];

  /// Fades the page in when the tab changes.
  late final _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 220), value: 1);

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  Widget _page(int i) {
    final key = ValueKey('$i-${_versions[i] ?? 0}');
    final tab = _initialTabs[i] ?? 0;
    return switch (i) {
      0 => DashboardScreen(key: key, onOpenTab: _open),
      1 => GivingScreen(key: key, initialTab: tab),
      2 => WorshipScreen(key: key, initialTab: tab),
      3 => ChurchScreen(key: key, initialTab: tab),
      _ => ProfileScreen(key: key),
    };
  }

  void _select(int i) {
    if (i != _index) _fade.forward(from: 0);
    setState(() {
      _index = i;
      _visited.add(i);
    });
  }

  /// Closes the menu and shows section [i], on inner [tab] when given.
  void _open(int i, [int? tab]) {
    _scaffold.currentState?.closeDrawer();
    if (i != _index) _fade.forward(from: 0);
    setState(() {
      // Rebuilt every time, since the member may have swiped to another tab since it was opened.
      if (tab != null) {
        _initialTabs[i] = tab;
        _versions[i] = (_versions[i] ?? 0) + 1;
      }
      _index = i;
      _visited.add(i);
    });
  }

  /// Closes the menu, then runs [action] with the shell's context (the menu's own context goes away when it closes).
  void _run(void Function(BuildContext context) action) {
    _scaffold.currentState?.closeDrawer();
    action(context);
  }

  @override
  Widget build(BuildContext context) {
    final sections = _sectionsFor(context.watch<Session>().account);
    // Android back from another tab returns to Home before leaving the app.
    return PrayerReminder(
      child: PopScope(
        canPop: _index == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _select(0);
        },
        child: Scaffold(
          key: _scaffold,
          drawer: _Menu(open: _open, run: _run, selected: _index),
          body: FadeTransition(
            opacity: CurvedAnimation(parent: _fade, curve: Curves.easeOut),
            child: IndexedStack(
              index: _index,
              children: [for (var i = 0; i < _destinations.length; i++) _visited.contains(i) ? _page(i) : const SizedBox.shrink()],
            ),
          ),
          bottomNavigationBar: BrandNavBar(
            items: [for (final i in sections) _destinations[i]],
            selectedIndex: sections.indexOf(_index),
            onSelected: (i) => _select(sections[i]),
            // With an even number of tabs there is no middle one to raise.
            centerIndex: sections.length.isOdd ? sections.indexOf(2) : null,
          ),
        ),
      ),
    );
  }
}

/// Menu button for the app bar of each main screen.
class MenuButton extends StatelessWidget {
  const MenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(icon: const Icon(Icons.menu), tooltip: 'Menu', onPressed: () => HomeShell.openMenu(context));
  }
}

class _Menu extends StatelessWidget {
  const _Menu({required this.open, required this.run, required this.selected});

  final void Function(int section, [int? tab]) open;
  final void Function(void Function(BuildContext context) action) run;
  final int selected;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final account = session.account;
    final m = session.member;
    final name = session.displayName;
    final photo = asText(m['photo_url']);
    final scheme = Theme.of(context).colorScheme;
    final onBrand = AppTones.on(scheme.primary);

    Widget tile(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1), child: child);
    Widget item(IconData icon, String label, int section, [int? tab]) => tile(ListTile(
          leading: Icon(icon),
          title: Text(label),
          selected: tab == null && selected == section,
          dense: tab != null,
          contentPadding: EdgeInsets.only(left: tab == null ? 16 : 24, right: 16),
          onTap: () => open(section, tab),
        ));
    Widget heading(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(28, 18, 16, 6),
          child: Text(text.toUpperCase(), style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w700, fontSize: 12.5, letterSpacing: 1)),
        );

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            decoration: BoxDecoration(gradient: AppTones.brand(scheme.primary)),
            padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 24, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BrandAvatar(name: name, photoUrl: photo),
                const SizedBox(height: 14),
                Text(name, style: TextStyle(color: onBrand, fontWeight: FontWeight.w700, fontSize: 18)),
                const SizedBox(height: 2),
                if (account.isMember || account.role.isNotEmpty)
                  Text(
                    account.isMember ? 'Member No. ${asText(m['member_no'])}' : account.role,
                    style: TextStyle(color: onBrand.withValues(alpha: .85), fontSize: 13.5),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          item(Icons.home_outlined, 'Home', 0),
          heading('Word of God'),
          for (final (i, t) in WorshipScreen.tabs.indexed) item(t.icon, t.label, 2, i),
          if (account.isMember) ...[
          tile(ListTile(
            leading: const Icon(Icons.edit_note),
            title: const Text('My Notes'),
            onTap: () => run((context) => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotesScreen()))),
          )),
          heading('My family & church'),
          for (final (i, t) in FamilyScreen.tabs.indexed)
            tile(ListTile(
              leading: Icon(t.icon),
              title: Text(t.label),
              dense: true,
              contentPadding: const EdgeInsets.only(left: 24, right: 16),
              onTap: () => run((context) => Navigator.push(context, MaterialPageRoute(builder: (_) => FamilyScreen(initialTab: i)))),
            )),
          heading('My pledges & support'),
          for (final (i, t) in GivingScreen.tabs.indexed) item(t.icon, t.label, 1, i),
          ],
          heading('Church'),
          item(Icons.campaign_outlined, 'Announcements', 3, 0),
          item(Icons.event_outlined, 'Programs', 3, 1),
          item(Icons.health_and_safety_outlined, 'Health Tips', 3, 2),
          item(Icons.school_outlined, 'Education Tips', 3, 3),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 24, vertical: 10), child: Divider()),
          if (account.isMember) ...[
          tile(ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Notifications'),
            onTap: () => run((context) => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()))),
          )),
          tile(ListTile(
            leading: const Icon(Icons.tune),
            title: const Text('Notification settings'),
            onTap: () => run((context) => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()))),
          )),
          ],
          item(Icons.person_outline, 'My Profile', 4),
          if (account.isMember) tile(ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Edit profile'),
            onTap: () => run((context) => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()))),
          )),
          tile(ListTile(
            leading: const Icon(Icons.lock_reset),
            title: const Text('Change password'),
            onTap: () => run((context) => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen()))),
          )),
          tile(ListTile(
            leading: Icon(Icons.logout, color: scheme.error),
            title: Text('Sign out', style: TextStyle(color: scheme.error)),
            onTap: () => run((context) => confirmSignOut(context, context.read<Session>())),
          )),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
