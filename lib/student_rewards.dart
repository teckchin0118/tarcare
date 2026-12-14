import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';

class StudentRewardsPage extends StatefulWidget {
  const StudentRewardsPage({super.key});

  @override
  State<StudentRewardsPage> createState() => _StudentRewardsPageState();
}

class _StudentRewardsPageState extends State<StudentRewardsPage> {

  int points = 0;
  List<Map<String, dynamic>> history = [];
  List<Map<String, dynamic>> rewards = [];
  List<Map<String, dynamic>> codes = [];
  bool loading = true;
  bool redeeming = false;
  String? errorText;
  String get myId => supabase.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    loadRewards();
  }

  Future<void> loadRewards() async {
    try {
      final profile = await supabase
          .from('profiles')
          .select('points')
          .eq('id', myId)
          .single();

      final ledger = await supabase
          .from('points_ledger')
          .select('delta, reason, created_at, reports(code)')
          .eq('user_id', myId)
          .order('created_at', ascending: false);

      final rewardRows = await supabase
          .from('rewards')
          .select('id, name, cost')
          .eq('active', true)
          .order('cost');

      final codeRows = await supabase
          .from('redemptions')
          .select('code, created_at, rewards(name)')
          .eq('user_id', myId)
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        points = profile['points'] ?? 0;
        history = ledger;
        rewards = rewardRows;
        codes = codeRows;
        loading = false;
        errorText = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorText = 'Cannot load rewards. Pull down to try again.';
        loading = false;
      });
    }
  }

  int get earned {
    var total = 0;
    for (final h in history) {
      final delta = h['delta'] as int;
      if (delta > 0) total += delta;
    }
    return total;
  }

  String historyTitle(Map<String, dynamic> h) {
    final String code = h['reports']?['code'] ?? 'report';
    switch (h['reason']) {
      case 'verified':
        return '$code verified';
      case 'photo_bonus':
        return 'Photo bonus, $code';
      case 'confirmed_fix':
        return 'Confirmed $code';
      case 'redeem':
        return 'Redeemed a reward';
      default:
        return h['reason'];
    }
  }

  Future<void> showCode({
    required String title,
    required String rewardName,
    required String code,
    String? note,
  }) {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: .min,
          children: [
            Text('Show this code at the counter for $rewardName:'),
            const SizedBox(height: 16),
            SelectableText(
              code,
              style: const TextStyle(fontSize: 28, fontWeight: .bold, letterSpacing: 4),
            ),
            if (note != null) ...[
              const SizedBox(height: 8),
              Text(
                note,
                style: TextStyle(fontSize: 12, color: context.faint),
              ),
            ],
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> redeem(Map<String, dynamic> reward) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Redeem ${reward['name']}?'),
        content: Text('This uses ${formatPoints(reward['cost'])} of your ${formatPoints(points)} points.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Redeem'),
          ),
        ],
      ),
    );
    if (sure != true) return;

    setState(() {
      redeeming = true;
    });

    try {
      final result = await supabase.rpc(
        'redeem_reward',
        params: {'p_reward_id': reward['id']},
      );
      await loadRewards();
      if (!mounted) return;
      await showCode(
        title: 'Redeemed!',
        rewardName: result['reward'],
        code: result['code'],
        note: 'You can find it again under "My codes".',
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot redeem. Check your internet.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          redeeming = false;
        });
      }
    }
  }

  Widget sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: .bold)),
    );
  }

  Widget pointsCard() {
    final level = levelIndex(earned);
    final isTop = level == levelStarts.length - 1;
    final start = levelStarts[level];
    final next = isTop ? start : levelStarts[level + 1];
    final progress = isTop ? 1.0 : (earned - start) / (next - start);

    return Card(
      color: AppColors.navy,
      shape: RoundedRectangleBorder(borderRadius: .circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            const Text('Your points', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 4),
            Row(
              children: [
                const PointsBadge(size: 32),
                const SizedBox(width: 8),
                Text(
                  formatPoints(points),
                  style: const TextStyle(fontSize: 34, fontWeight: .bold, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Campus Guardian, ${levelNames[level]}',
              style: const TextStyle(fontWeight: .w600, color: Colors.white),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: .circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: AppColors.points,
                backgroundColor: Colors.white24,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isTop
                  ? 'Top level reached. Thank you!'
                  : '${formatPoints(next - earned)} points to ${levelNames[level + 1]}',
              style: const TextStyle(fontSize: 12, color: Colors.white60),
            ),
          ],
        ),
      ),
    );
  }

  Widget earnRow(String plus, String label) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFFBEFD6),
        child: Text(
          plus,
          style: const TextStyle(color: Color(0xFFA46A00), fontWeight: .bold, fontSize: 13),
        ),
      ),
      title: Text(label),
    );
  }

  Widget rewardTile(Map<String, dynamic> reward) {
    final cost = reward['cost'] as int;
    final enough = points >= cost;
    return Card(
      child: ListTile(
        leading: const IconTile(icon: Icons.card_giftcard, color: AppColors.high),
        title: Text(reward['name']),
        subtitle: Text('${formatPoints(cost)} points'),
        trailing: FilledButton(
          onPressed: enough && !redeeming ? () => redeem(reward) : null,
          child: Text(enough ? 'Redeem' : 'Need ${formatPoints(cost - points)}'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rewards')),
      body: SafeArea(
        top: false,
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
          onRefresh: loadRewards,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (errorText != null)
                Text(errorText!, style: const TextStyle(color: AppColors.critical)),
              pointsCard(),
              sectionTitle('How you earn'),
              earnRow('+25', 'Verified report'),
              earnRow('+10', 'Confirm and rate a fix'),
              earnRow('+5', 'Photo attached'),
              sectionTitle('Redeem'),
              if (rewards.isEmpty)
                Text('No rewards right now.', style: TextStyle(color: context.faint)),
              ...rewards.map(rewardTile),
              if (codes.isNotEmpty) ...[
                sectionTitle('My codes'),
                for (final c in codes)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.confirmation_number_outlined),
                    title: Text(c['rewards']?['name'] ?? 'Reward'),
                    subtitle: Text(formatDay(c['created_at'])),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => showCode(
                      title: 'Your code',
                      rewardName: c['rewards']?['name'] ?? 'this reward',
                      code: c['code'],
                    ),
                  ),
              ],
              sectionTitle('History'),
              if (history.isEmpty)
                Text(
                  'No points yet. Send a report to earn points.',
                  style: TextStyle(color: context.faint),
                ),
              for (final h in history)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(historyTitle(h)),
                  subtitle: Text(formatDay(h['created_at'])),
                  trailing: Text(
                    (h['delta'] as int) > 0 ? '+${h['delta']}' : '${h['delta']}',
                    style: TextStyle(
                      fontWeight: .bold,
                      color: (h['delta'] as int) > 0 ? AppColors.low : AppColors.critical,
                    ),
                  ),
                ),
              const SizedBox(height: 16)
            ],
          ),
        ),
      ),
    );
  }
}
