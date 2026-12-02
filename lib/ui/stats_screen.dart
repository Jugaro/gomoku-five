import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_services.dart' as app_services;
import '../profile/profile_store.dart';
import '../profile/stats_store.dart';
import '../settings/app_settings.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key, this.store, this.profileStore});

  final StatsStore? store;
  final ProfileStore? profileStore;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late final StatsStore _store = widget.store ?? app_services.statsStore;
  late final ProfileStore _profileStore =
      widget.profileStore ?? ProfileStore();
  StatsData? _stats;
  String? _nickname;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final stats = await _store.load();
    final nickname = await _profileStore.loadNickname();
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _nickname = nickname;
    });
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    return Scaffold(
      appBar: AppBar(title: const Text('Статистика')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: stats == null
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    children: [
                      Text(
                        _nickname ?? 'Игрок',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      _StatRow(
                        label: 'Против ИИ · лёгкий',
                        wins: stats.aiWinsFor(AiDifficulty.easy),
                        losses: stats.aiLossesFor(AiDifficulty.easy),
                      ),
                      _StatRow(
                        label: 'Против ИИ · средний',
                        wins: stats.aiWinsFor(AiDifficulty.medium),
                        losses: stats.aiLossesFor(AiDifficulty.medium),
                      ),
                      _StatRow(
                        label: 'Против ИИ · сложный',
                        wins: stats.aiWinsFor(AiDifficulty.hard),
                        losses: stats.aiLossesFor(AiDifficulty.hard),
                      ),
                      _StatRow(
                        label: 'Онлайн',
                        wins: stats.onlineWins,
                        losses: stats.onlineLosses,
                      ),
                      const Divider(height: 28),
                      Text('Всего игр: ${stats.totalGames}'),
                      const SizedBox(height: 4),
                      Text('Всего ходов: ${stats.totalMoves}'),
                      const SizedBox(height: 4),
                      Text('Последняя игра: ${_formatDate(stats.lastGameAt)}'),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.label,
    required this.wins,
    required this.losses,
  });

  final String label;
  final int wins;
  final int losses;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text('Победы: $wins · Поражения: $losses'),
        ],
      ),
    );
  }
}

String _formatDate(DateTime? value) {
  if (value == null) return '—';
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(value.day)}.${two(value.month)}.${value.year} '
      '${two(value.hour)}:${two(value.minute)}';
}
