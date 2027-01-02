import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/remote_view.dart';
import '../widgets/ui.dart';

typedef FamilyTab = ({String section, String label, IconData icon, String empty});

/// My Family & Church, as on the website: the member's children in the registers, and the
/// departments they belong to.
class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key, this.initialTab = 0});

  /// Tab to show first, an index into [tabs].
  final int initialTab;

  static const List<FamilyTab> tabs = [
        (section: 'baptism', label: 'Baptism Register', icon: Icons.water_drop_outlined, empty: 'No baptism records are linked to your account.'),
        (section: 'sunday', label: 'Sunday School', icon: Icons.child_care, empty: 'No Sunday School children are linked to your account.'),
        (section: 'youth', label: 'Youth Registry', icon: Icons.groups_outlined, empty: 'No youth records are linked to your account.'),
        (section: 'departments', label: 'Departments', icon: Icons.account_tree_outlined, empty: 'You are not in any department yet.'),
      ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: tabs.length,
      initialIndex: initialTab.clamp(0, tabs.length - 1),
      child: Scaffold(
        appBar: BrandAppBar(
          leading: const BackButton(),
          title: 'My Family & Church',
          tabs: [for (final t in tabs) t.label],
          scrollableTabs: true,
        ),
        body: TabBarView(children: [for (final t in tabs) _FamilyTab(tab: t)]),
      ),
    );
  }
}

class _FamilyTab extends StatelessWidget {
  const _FamilyTab({required this.tab});

  final FamilyTab tab;

  @override
  Widget build(BuildContext context) {
    final api = context.read<Session>().api;
    return RemoteView(
      load: () => api.get('family_church', {'section': tab.section}),
      builder: (context, data) {
        final items = List<Map<String, dynamic>>.from(data['items'] as List? ?? []);
        if (items.isEmpty) return MessageView(icon: tab.icon, message: '${tab.empty}\nIf something is missing, please speak to the church office.');
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [for (final item in items) _RecordCard(tab: tab, item: item)],
        );
      },
    );
  }
}

/// One record: its name, status, and the details that were filled in.
class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.tab, required this.item});

  final FamilyTab tab;
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    String money(String key) => item[key] == null ? '' : ugx(item[key]);
    String date(String key) => asText(item[key]).isEmpty ? '' : formatDate(item[key]);
    final (String title, List<(String, String)> details) = switch (tab.section) {
      'baptism' => (
          asText(item['candidate_name'], 'Child'),
          [
            ('Baptism No', asText(item['baptism_no'])),
            ('Type', asText(item['baptism_type'])),
            ('Date', date('baptism_date')),
            ('Baptism fee', money('fee_amount')),
            ('Amount paid', money('amount_paid')),
            if (asDouble(item['balance']) > 0) ('Balance', money('balance')),
            ('Payment', asText(item['payment_status'])),
            ('Certificate', asText(item['certificate'])),
          ]
        ),
      'sunday' => (
          asText(item['pupil_name'], 'Child'),
          [('Pupil No', asText(item['pupil_no'])), ('Class', asText(item['class_name'])), ('Parent or guardian', asText(item['parent_guardian']))]
        ),
      'youth' => (asText(item['youth_name'], 'Youth'), [('Youth No', asText(item['youth_no']))]),
      _ => (asText(item['name'], 'Department'), [('About', asText(item['description']))]),
    };
    final status = asText(item['status']);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconBadge(tab.icon),
                const SizedBox(width: 14),
                Expanded(child: Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700))),
                if (status.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  status.toLowerCase() == 'active' ? Pill(status, color: AppColors.successSoft, textColor: AppColors.success) : Pill(status),
                ],
              ],
            ),
            for (final (label, value) in details)
              if (value.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 118, child: Text(label, style: TextStyle(color: muted, fontSize: 13.5))),
                      Expanded(child: Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.35))),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
