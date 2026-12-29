import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/daily_verses.dart';
import '../core/format.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/remote_view.dart';
import '../widgets/ui.dart';
import 'faith_views.dart';
import 'home_shell.dart';
import 'notes_screen.dart';
import 'notifications_screen.dart';
import 'prayer_views.dart';
import 'word_views.dart';
import 'worship_screen.dart';

/// Home: a greeting and shortcuts, then the Word for today, prayer, devotional and latest service summary, what's next at
/// church, announcements and last the member's pledges.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenTab});

  /// Opens a section of the app (1 = Pledges, 2 = Word, 3 = Church), on an inner tab when given.
  final void Function(int section, [int? tab]) onOpenTab;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final branding = session.branding;
    return Scaffold(
      appBar: BrandAppBar(
        leading: const MenuButton(),
        title: branding.name,
        subtitle: branding.subtitle,
        showLogo: true,
        rounded: false,
        actions: const [NotificationBell()],
      ),
      body: RemoteView(
        load: () => session.api.get('dashboard'),
        builder: (context, data) {
          final member = Map<String, dynamic>.from(
            data['member'] as Map? ?? session.member,
          );
          final verses = List<Map<String, dynamic>>.from(
            data['verses'] as List? ?? [],
          );
          final pledges = asMap(data['pledges']);
          final announcements = List<Map<String, dynamic>>.from(
            data['announcements'] as List? ?? [],
          );
          final programs = List<Map<String, dynamic>>.from(
            data['programs'] as List? ?? [],
          );
          final summary = asMap(data['service_summary']);
          final prayer = asMap(data['prayer']);
          final devotional = asMap(data['devotional']);
          final reading = asMap(data['word_reading']);
          final summaryDate = DateTime.tryParse(asText(summary['service_date']));
          const side = EdgeInsets.symmetric(horizontal: AppSpace.page);
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              _Header(
                member: member,
                hero: _Stories(
                  onOpen: onOpenTab,
                  unreadWord: reading.isNotEmpty && reading['read_today'] != true,
                  newDevotional: devotional.isNotEmpty && asMap(devotional['amen'])['mine'] != true,
                  newSummary: summaryDate != null && DateTime.now().difference(summaryDate).inDays <= 7,
                ),
              ),
              Padding(
                padding: side,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 10),
                    // The server puts the Word for today first.
                    TodayWordCard(
                      verse: verses.isEmpty ? _localVerse() : verses.first,
                      reading: reading,
                      amen: data['word_amen'],
                      onMore: () => onOpenTab(2, WorshipScreen.wordTab),
                    ),
                    if (prayer.isNotEmpty)
                      PrayNowCard(
                        prayer: prayer,
                        onMore: () => onOpenTab(2, WorshipScreen.prayersTab),
                      ),
                    if (devotional.isNotEmpty) ...[
                      SectionTitle(
                        "Today's devotional",
                        actionLabel: 'All',
                        onAction: () => onOpenTab(2, WorshipScreen.growTab),
                      ),
                      FaithCard(item: devotional),
                    ],
                    if (summary.isNotEmpty) ...[
                      SectionTitle(
                        'From our last service',
                        actionLabel: 'All',
                        onAction: () => onOpenTab(2, WorshipScreen.summariesTab),
                      ),
                      ServiceSummaryCard(summary: summary),
                    ],
                    SectionTitle(
                      'Up next',
                      actionLabel: 'All programs',
                      onAction: () => onOpenTab(3, 1),
                    ),
                    if (programs.isEmpty)
                      const EmptyNote(
                        icon: Icons.event_busy,
                        text: 'No upcoming programs.',
                      ),
                    for (final (i, p) in programs.indexed)
                      _ProgramCard(
                        program: p,
                        featured: i == 0,
                        onTap: () => onOpenTab(3, 1),
                      ),
                    SectionTitle(
                      'Announcements',
                      actionLabel: 'All',
                      onAction: () => onOpenTab(3, 0),
                    ),
                    if (announcements.isEmpty)
                      const EmptyNote(
                        icon: Icons.notifications_none,
                        text: 'No announcements right now.',
                      ),
                    for (final a in announcements)
                      _AnnouncementCard(
                        announcement: a,
                        onTap: () => onOpenTab(3, 0),
                      ),
                    if (session.account.isMember) ...[
                      SectionTitle(
                        'My pledges',
                        actionLabel: 'View',
                        onAction: () => onOpenTab(1, 0),
                      ),
                      _PledgeSummary(
                        pledges: pledges,
                        onTap: () => onOpenTab(1, 0),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// "Good morning" for the hour of [now].
String _timeOfDayGreeting(DateTime now) => switch (now.hour) {
  < 12 => 'Good morning',
  < 17 => 'Good afternoon',
  _ => 'Good evening',
};

/// Brand panel that continues the app bar, with the greeting and the "Today" card overlapping its edge.
class _Header extends StatelessWidget {
  const _Header({required this.member, required this.hero});

  final Map<String, dynamic> member;
  final Widget hero;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = AppTones.on(scheme.primary);
    final now = DateTime.now();
    final session = context.watch<Session>();
    final firstName = asText(member['full_name'], session.displayName).split(' ').first;
    final account = session.account;
    final role = account.role;
    Widget tag(IconData icon, String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fg.withValues(alpha: .9)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: 84,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppTones.brand(scheme.primary),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(AppRadius.header + 6),
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_timeOfDayGreeting(now)} · ${formatDate(now.toIso8601String(), 'EEEE, d MMMM')}'
                        .toUpperCase(),
                    style: TextStyle(
                      color: fg.withValues(alpha: .8),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .9,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Welcome back, $firstName',
                    style: TextStyle(
                      color: fg,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      letterSpacing: -.3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (account.isMember)
                        tag(
                          Icons.badge_outlined,
                          'Member No: ${asText(member['member_no'], '-')}',
                        ),
                      if (role.isNotEmpty && role.toLowerCase() != 'member')
                        tag(Icons.verified_user_outlined, role),
                      if (asText(member['pledge_no']).isNotEmpty)
                        tag(
                          Icons.handshake_outlined,
                          'Pledge No: ${member['pledge_no']}',
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
              child: hero,
            ),
          ],
        ),
      ],
    );
  }
}

/// Scripture from the app's own daily list, for a website that sends none.
Map<String, dynamic> _localVerse() {
  final verse = verseForDay();
  return {'reference': verse.reference, 'verse_text': verse.text, 'translation': 'KJV'};
}

/// Circles for what members open most, four to a row so all are in view. A gold ring means there is something new.
class _Stories extends StatelessWidget {
  const _Stories({required this.onOpen, required this.unreadWord, required this.newSummary, required this.newDevotional});

  final void Function(int section, [int? tab]) onOpen;
  final bool unreadWord;
  final bool newSummary;
  final bool newDevotional;

  @override
  Widget build(BuildContext context) {
    final isMember = context.watch<Session>().account.isMember;
    // Null opens the member's notes.
    final items = <(IconData, String, int?, int, bool)>[
      (Icons.auto_stories_outlined, 'Word', 2, WorshipScreen.wordTab, unreadWord),
      (Icons.volunteer_activism_outlined, 'Pray', 2, WorshipScreen.prayersTab, false),
      (Icons.church_outlined, 'Sunday', 2, WorshipScreen.summariesTab, newSummary),
      (Icons.spa_outlined, 'Grow', 2, WorshipScreen.growTab, newDevotional),
      (Icons.event_outlined, 'Programs', 3, 1, false),
      (Icons.campaign_outlined, 'News', 3, 0, false),
      (Icons.forum_outlined, 'Testimonies', 2, WorshipScreen.testimoniesTab, false),
      if (isMember) (Icons.edit_note, 'Notes', null, 0, false) else (Icons.school_outlined, 'Education', 3, 3, false),
    ];
    return Card(
      child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: LayoutBuilder(
        builder: (context, box) => Wrap(
          runSpacing: 10,
          children: [
            for (final (icon, label, section, tab, isNew) in items)
              InkWell(
                key: Key('story-$label'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => section == null ? Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const NotesScreen())) : onOpen(section, tab),
                child: SizedBox(
                  width: box.maxWidth >= 720 ? 90 : box.maxWidth / 4,
                  child: Column(
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: isNew ? AppColors.gold : AppColors.outline, width: isNew ? 3 : 1.5)),
                        child: DecoratedBox(
                          decoration: BoxDecoration(shape: BoxShape.circle, color: isNew ? AppColors.purple : Colors.white),
                          child: Icon(icon, color: isNew ? Colors.white : AppColors.purple, size: 25),
                        ),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      ),
    );
  }
}

class _PledgeSummary extends StatelessWidget {
  const _PledgeSummary({required this.pledges, required this.onTap});

  final Map<String, dynamic> pledges;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pledged = asDouble(pledges['total_pledged']);
    final paid = asDouble(pledges['total_paid']);
    if (pledged <= 0) {
      return const EmptyNote(
        icon: Icons.handshake_outlined,
        text: 'You have no pledges recorded.',
      );
    }
    final progress = (paid / pledged).clamp(0.0, 1.0);
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final percent = (progress * 100).round();
    return TapCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Semantics(
                label: '$percent percent of pledges paid',
                excludeSemantics: true,
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        backgroundColor: scheme.primary.withValues(alpha: .1),
                      ),
                      Center(
                        child: Text(
                          '$percent%',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Paid so far',
                      style: TextStyle(color: muted, fontSize: 13.5),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        ugx(paid),
                        style: Theme.of(
                          context,
                        ).textTheme.titleLarge?.copyWith(fontSize: 22),
                      ),
                    ),
                    if (asDouble(pledges['open']) > 0)
                      Text(
                        '${asDouble(pledges['open']).round()} open pledge${asDouble(pledges['open']).round() == 1 ? '' : 's'}',
                        style: TextStyle(color: muted, fontSize: 12.5),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: .04),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _Figure(label: 'Pledged', value: ugx(pledged)),
                ),
                Container(
                  width: 1,
                  height: 34,
                  color: scheme.primary.withValues(alpha: .12),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _Figure(
                    label: 'Balance',
                    value: ugx(pledges['balance']),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
          ),
        ),
      ],
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({required this.announcement, required this.onTap});

  final Map<String, dynamic> announcement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final priority = asText(announcement['priority']);
    final scheme = Theme.of(context).colorScheme;
    final date = formatDate(announcement['published_at']);
    return TapCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnnouncementIcon(priority),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      asText(announcement['title']),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    ?Pill.priority(priority),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  asText(announcement['message']),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                if (date != '-') ...[
                  const SizedBox(height: 6),
                  Text(
                    date,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgramCard extends StatelessWidget {
  const _ProgramCard({
    required this.program,
    required this.featured,
    required this.onTap,
  });

  final Map<String, dynamic> program;
  final bool featured;
  final VoidCallback onTap;

  /// "Today", "Tomorrow" or "In 3 days" for a program within the coming week.
  static String? _countdown(Object? date) {
    final parsed = DateTime.tryParse(asText(date));
    if (parsed == null) return null;
    final now = DateTime.now();
    final days = DateTime(
      parsed.year,
      parsed.month,
      parsed.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
    return switch (days) {
      0 => 'Today',
      1 => 'Tomorrow',
      > 1 && < 7 => 'In $days days',
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = program;
    final scheme = Theme.of(context).colorScheme;
    final meta = [
      formatDate(p['program_date'], 'EEEE'),
      formatTime(p['start_time']),
      asText(p['venue']),
    ].where((s) => s.isNotEmpty && s != '-').join(' · ');
    final countdown = featured ? _countdown(p['program_date']) : null;
    return TapCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      borderColor: featured ? scheme.secondary.withValues(alpha: .55) : null,
      child: Row(
        children: [
          DateBadge(p['program_date']),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (countdown != null) ...[
                  Pill(
                    countdown,
                    color: AppTones.soft(scheme.secondary),
                    textColor: AppTones.deep(scheme.secondary),
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  asText(p['title']),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    meta,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
        ],
      ),
    );
  }
}
