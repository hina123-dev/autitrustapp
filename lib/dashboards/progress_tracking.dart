import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:autitrustapp/core/themes/app_colors.dart';
import 'package:autitrustapp/storage/risk_history_entry.dart';
import 'package:autitrustapp/storage/risk_history_firestore.dart';
import 'package:autitrustapp/storage/game_history_entry.dart';
import 'package:autitrustapp/storage/game_history_firestore.dart';

class _ProgressData {
  final List<RiskHistoryEntry> riskHistory;
  final List<GameHistoryEntry> gameHistory;

  const _ProgressData({
    required this.riskHistory,
    required this.gameHistory,
  });

  const _ProgressData.empty()
      : riskHistory = const [],
        gameHistory = const [];

  DateTime? get firstOverallDate {
    final dates = <DateTime>[
      ...riskHistory.map((e) => e.createdAt),
      ...gameHistory.map((e) => e.createdAt),
    ]..sort();

    return dates.isEmpty ? null : dates.first;
  }

  DateTime? get latestOverallDate {
    final dates = <DateTime>[
      ...riskHistory.map((e) => e.createdAt),
      ...gameHistory.map((e) => e.createdAt),
    ]..sort();

    return dates.isEmpty ? null : dates.last;
  }
}

class ProgressScreen extends StatefulWidget {
  final String? patientUid;
  final Function(int)? onTabChange;

  const ProgressScreen({
    super.key,
    this.patientUid,
    this.onTabChange,
  });

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  late Future<_ProgressData> _progressFuture;

  @override
  void initState() {
    super.initState();
    _progressFuture = _loadProgressData();
  }

  @override
  void didUpdateWidget(covariant ProgressScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.patientUid != widget.patientUid || oldWidget.key != widget.key) {
      _progressFuture = _loadProgressData();
    }
  }

  Future<_ProgressData> _loadProgressData() async {
    final uid = widget.patientUid ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const _ProgressData.empty();

    final riskHistory = await RiskHistoryFirestore.allNewestFirst(uid);
    final gameHistory = await GameHistoryFirestore.allNewestFirst(uid);

    return _ProgressData(
      riskHistory: riskHistory,
      gameHistory: gameHistory,
    );
  }

  Future<void> _refreshProgressData() async {
    setState(() {
      _progressFuture = _loadProgressData();
    });
    await _progressFuture;
  }

  void _handleBack(BuildContext context) {
    if (widget.onTabChange != null) {
      widget.onTabChange!(0);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/parent-shell');
    }
  }

  Color _riskColor(String level) {
    switch (level.trim().toLowerCase()) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'high':
        return Colors.redAccent;
      default:
        return AppColors.medicalTeal;
    }
  }

  String _riskLabel(String level) {
    switch (level.trim().toLowerCase()) {
      case 'low':
        return 'Low';
      case 'medium':
        return 'Medium';
      case 'high':
        return 'High';
      default:
        return 'Unknown';
    }
  }

  double _riskToY(String level) {
    switch (level.trim().toLowerCase()) {
      case 'low':
        return 0;
      case 'medium':
        return 1;
      case 'high':
        return 2;
      default:
        return 0;
    }
  }

  int _riskCount(List<RiskHistoryEntry> history, String level) {
    return history.where((e) => e.riskLevel.trim().toLowerCase() == level).length;
  }

  double _latestPercent(RiskHistoryEntry? latest) {
    if (latest == null) return 0;
    return latest.confidencePercent.clamp(0, 100).toDouble();
  }

  double? _changePercent(List<RiskHistoryEntry> newestFirst) {
    if (newestFirst.length < 2) return null;
    final latest = newestFirst[0].confidencePercent.clamp(0, 100).toDouble();
    final previous = newestFirst[1].confidencePercent.clamp(0, 100).toDouble();
    return latest - previous;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final titleColor = isDark ? Colors.white : AppColors.navyPrimary;
    final subtitleColor = isDark ? AppColors.darkTextSecondary : AppColors.textMuted;
    final cardColor = isDark ? AppColors.darkSurface : Colors.white;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightCardBorder;

    return FutureBuilder<_ProgressData>(
      future: _progressFuture,
      builder: (context, snapshot) {
        final data = snapshot.data ?? const _ProgressData.empty();
        final riskNewestFirst = data.riskHistory;
        final gamesNewestFirst = data.gameHistory;

        final riskOldestFirst = [...riskNewestFirst]
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

        final latestRisk = riskNewestFirst.isNotEmpty ? riskNewestFirst.first : null;
        final latestPercent = _latestPercent(latestRisk);
        final changePercent = _changePercent(riskNewestFirst);
        final isLoading = snapshot.connectionState == ConnectionState.waiting;

        final spots = <FlSpot>[
          for (int i = 0; i < riskOldestFirst.length; i++)
            FlSpot(i.toDouble(), _riskToY(riskOldestFirst[i].riskLevel)),
        ];

        final maxX = spots.length <= 1 ? 1.0 : (spots.length - 1).toDouble();

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: theme.appBarTheme.backgroundColor,
            elevation: isDark ? 0 : 0.5,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppColors.medicalTeal,
                size: 20,
              ),
              onPressed: () => _handleBack(context),
            ),
            title: Text(
              widget.patientUid == null ? 'Progress History' : 'Patient Progress',
              style: TextStyle(
                color: titleColor,
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
          ),
          body: SafeArea(
            child: RefreshIndicator(
              color: AppColors.medicalTeal,
              onRefresh: _refreshProgressData,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                children: [
                  _HeaderCard(
                    isDark: isDark,
                    firstDate: data.firstOverallDate,
                    latestDate: data.latestOverallDate,
                  ),
                  const SizedBox(height: 22),
                  if (isLoading)
                    _LoadingCard(
                      isDark: isDark,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      subtitleColor: subtitleColor,
                    ),
                  if (isLoading) const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          title: 'Total Checks',
                          value: riskNewestFirst.isEmpty ? '--' : '${riskNewestFirst.length}',
                          icon: Icons.analytics_rounded,
                          color: AppColors.medicalTeal,
                          isDark: isDark,
                          cardColor: cardColor,
                          borderColor: borderColor,
                          titleColor: titleColor,
                          subtitleColor: subtitleColor,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _StatCard(
                          title: 'Latest Risk',
                          value: latestRisk == null ? '--' : _riskLabel(latestRisk.riskLevel),
                          icon: Icons.health_and_safety_rounded,
                          color: latestRisk == null ? AppColors.medicalTeal : _riskColor(latestRisk.riskLevel),
                          valueColor: latestRisk == null ? null : _riskColor(latestRisk.riskLevel),
                          isDark: isDark,
                          cardColor: cardColor,
                          borderColor: borderColor,
                          titleColor: titleColor,
                          subtitleColor: subtitleColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _LatestRiskPercentCard(
                    latest: latestRisk,
                    percent: latestPercent,
                    riskLabel: latestRisk == null ? 'Unknown' : _riskLabel(latestRisk.riskLevel),
                    riskColor: latestRisk == null ? AppColors.medicalTeal : _riskColor(latestRisk.riskLevel),
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                  ),
                  const SizedBox(height: 14),
                  _ImprovementChangeCard(
                    changePercent: changePercent,
                    latest: latestRisk,
                    previous: riskNewestFirst.length >= 2 ? riskNewestFirst[1] : null,
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                  ),
                  const SizedBox(height: 26),
                  _SectionTitle(
                    title: 'Risk Trend',
                    subtitle: riskOldestFirst.isEmpty ? 'No chart data available yet' : '${riskOldestFirst.length} prediction points',
                    icon: Icons.show_chart_rounded,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                  ),
                  const SizedBox(height: 14),
                  _RiskTrendChart(
                    spots: spots,
                    history: riskOldestFirst,
                    maxX: maxX,
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    subtitleColor: subtitleColor,
                  ),
                  const SizedBox(height: 26),
                  _SectionTitle(
                    title: 'Risk Percentage Chart',
                    subtitle: riskOldestFirst.isEmpty ? 'No percentage data available yet' : 'ASD chance percentage for each check',
                    icon: Icons.bar_chart_rounded,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                  ),
                  const SizedBox(height: 14),
                  _RiskPercentageChart(
                    history: riskOldestFirst,
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    subtitleColor: subtitleColor,
                  ),
                  const SizedBox(height: 26),
                  _SectionTitle(
                    title: 'Risk Level Count',
                    subtitle: riskNewestFirst.isEmpty ? 'No risk count available yet' : 'Low, medium and high result distribution',
                    icon: Icons.stacked_bar_chart_rounded,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                  ),
                  const SizedBox(height: 14),
                  _RiskLevelCountChart(
                    lowCount: _riskCount(riskNewestFirst, 'low'),
                    mediumCount: _riskCount(riskNewestFirst, 'medium'),
                    highCount: _riskCount(riskNewestFirst, 'high'),
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    subtitleColor: subtitleColor,
                  ),
                  const SizedBox(height: 26),
                  _SectionTitle(
                    title: 'Therapy Game Progress',
                    subtitle: 'Games completed by the child',
                    icon: Icons.sports_esports_rounded,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                  ),
                  const SizedBox(height: 14),
                  _GameProgressSection(
                    games: gamesNewestFirst,
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                  ),
                  const SizedBox(height: 26),
                  _SectionTitle(
                    title: 'Log History',
                    subtitle: 'All saved assessment results',
                    icon: Icons.history_rounded,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                  ),
                  const SizedBox(height: 14),
                  if (riskNewestFirst.isEmpty)
                    _EmptyStateCard(
                      isDark: isDark,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      titleColor: titleColor,
                      subtitleColor: subtitleColor,
                    )
                  else
                    ...riskNewestFirst.map(
                          (e) => _HistoryTile(
                        entry: e,
                        riskLabel: _riskLabel(e.riskLevel),
                        riskColor: _riskColor(e.riskLevel),
                        isDark: isDark,
                        cardColor: cardColor,
                        borderColor: borderColor,
                        titleColor: titleColor,
                        subtitleColor: subtitleColor,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

BoxDecoration _cardDecoration({
  required bool isDark,
  required Color cardColor,
  required Color borderColor,
  double radius = 22,
}) {
  return BoxDecoration(
    color: cardColor,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderColor, width: 1.2),
    boxShadow: isDark
        ? []
        : [
      BoxShadow(
        color: Colors.black.withOpacity(0.035),
        blurRadius: 12,
        offset: const Offset(0, 6),
      ),
    ],
  );
}

class _HeaderCard extends StatelessWidget {
  final bool isDark;
  final DateTime? firstDate;
  final DateTime? latestDate;

  const _HeaderCard({
    required this.isDark,
    required this.firstDate,
    required this.latestDate,
  });

  @override
  Widget build(BuildContext context) {
    final startedText = firstDate == null ? 'Start tracking' : DateFormat('dd MMM yyyy').format(firstDate!);
    final lastUpdatedText = latestDate == null ? 'No update yet' : DateFormat('dd MMM, hh:mm a').format(latestDate!);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: isDark
            ? null
            : const LinearGradient(
          colors: [Color(0xFF2EC4B6), Color(0xFF1B9AAA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        color: isDark ? AppColors.darkSurface : null,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: isDark ? AppColors.darkBorder : Colors.transparent, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 58,
                width: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(isDark ? 0.08 : 0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.14)),
                ),
                child: const Icon(Icons.auto_graph_rounded, color: Colors.white, size: 30),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Progress Overview',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Timeline summary for saved assessments and games',
                      style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _HeaderChip(icon: Icons.flag_rounded, label: 'Started\n$startedText')),
              const SizedBox(width: 10),
              Expanded(child: _HeaderChip(icon: Icons.update_rounded, label: 'Last updated\n$lastUpdatedText')),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeaderChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 46),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.14)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              softWrap: true,
              overflow: TextOverflow.visible,
              style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800, height: 1.25),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color titleColor;
  final Color subtitleColor;

  const _SectionTitle({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.titleColor,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            color: AppColors.medicalTeal.withOpacity(0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AppColors.medicalTeal, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: titleColor, fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(color: subtitleColor, fontSize: 12.5, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }
}

class _LoadingCard extends StatelessWidget {
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color subtitleColor;

  const _LoadingCard({
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(isDark: isDark, cardColor: cardColor, borderColor: borderColor),
      child: Row(
        children: [
          const SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.medicalTeal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Loading progress history...',
              style: TextStyle(color: subtitleColor, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Color? valueColor;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.valueColor,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(isDark: isDark, cardColor: cardColor, borderColor: borderColor, radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.visible,
            softWrap: true,
            style: TextStyle(color: subtitleColor, fontSize: 12, fontWeight: FontWeight.w600, height: 1.25),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.visible,
            softWrap: true,
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: valueColor ?? titleColor, height: 1.15),
          ),
        ],
      ),
    );
  }
}

class _LatestRiskPercentCard extends StatelessWidget {
  final RiskHistoryEntry? latest;
  final double percent;
  final String riskLabel;
  final Color riskColor;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;

  const _LatestRiskPercentCard({
    required this.latest,
    required this.percent,
    required this.riskLabel,
    required this.riskColor,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    final value = latest == null ? '--' : '${percent.toStringAsFixed(0)}%';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(isDark: isDark, cardColor: cardColor, borderColor: borderColor),
      child: Row(
        children: [
          Container(
            height: 66,
            width: 66,
            decoration: BoxDecoration(
              color: riskColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: riskColor.withOpacity(0.18)),
            ),
            child: Icon(Icons.percent_rounded, color: riskColor, size: 32),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Latest Risk Percentage', style: TextStyle(color: subtitleColor, fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: TextStyle(color: latest == null ? titleColor : riskColor, fontSize: 30, fontWeight: FontWeight.w900, height: 1),
                ),
                const SizedBox(height: 8),
                Text(
                  latest == null ? 'No latest assessment found yet' : '$riskLabel risk from the latest assessment',
                  maxLines: 2,
                  overflow: TextOverflow.visible,
                  style: TextStyle(color: subtitleColor, fontSize: 12.5, fontWeight: FontWeight.w500, height: 1.35),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: latest == null ? 0 : percent / 100,
                    minHeight: 7,
                    color: riskColor,
                    backgroundColor: riskColor.withOpacity(0.12),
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

class _ImprovementChangeCard extends StatelessWidget {
  final double? changePercent;
  final RiskHistoryEntry? latest;
  final RiskHistoryEntry? previous;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;

  const _ImprovementChangeCard({
    required this.changePercent,
    required this.latest,
    required this.previous,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    final hasChange = changePercent != null && latest != null && previous != null;
    final change = changePercent ?? 0;
    final improved = change < -0.5;
    final increased = change > 0.5;
    final same = hasChange && !improved && !increased;

    final latestValue = latest == null ? '--' : '${latest!.confidencePercent.clamp(0, 100).toStringAsFixed(0)}%';
    final previousValue = previous == null ? '--' : '${previous!.confidencePercent.clamp(0, 100).toStringAsFixed(0)}%';

    final changeColor = !hasChange
        ? AppColors.medicalTeal
        : same
        ? AppColors.medicalTeal
        : improved
        ? Colors.green
        : Colors.redAccent;

    final icon = !hasChange
        ? Icons.compare_arrows_rounded
        : same
        ? Icons.drag_handle_rounded
        : improved
        ? Icons.trending_down_rounded
        : Icons.trending_up_rounded;

    final value = !hasChange
        ? '--'
        : same
        ? 'No clear change'
        : '${change.abs().toStringAsFixed(0)}% ${improved ? 'Improved' : 'Increased'}';

    final subtitle = !hasChange
        ? 'At least 2 assessments are needed to compare progress.'
        : same
        ? 'Latest ASD chance is almost the same as the previous check.'
        : improved
        ? 'Yes, this means improvement because latest ASD chance is lower than the previous check.'
        : 'This is not improvement because latest ASD chance is higher than the previous check.';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(isDark: isDark, cardColor: cardColor, borderColor: borderColor),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(color: changeColor.withOpacity(0.12), borderRadius: BorderRadius.circular(18)),
            child: Icon(icon, color: changeColor, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Improvement / Change', style: TextStyle(color: subtitleColor, fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.visible,
                  style: TextStyle(color: hasChange ? changeColor : titleColor, fontSize: 20, fontWeight: FontWeight.w900, height: 1.15),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _CompareMiniBox(label: 'Previous', value: previousValue, color: AppColors.medicalTeal, subtitleColor: subtitleColor)),
                    const SizedBox(width: 8),
                    Expanded(child: _CompareMiniBox(label: 'Latest', value: latestValue, color: changeColor, subtitleColor: subtitleColor)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  maxLines: 3,
                  overflow: TextOverflow.visible,
                  style: TextStyle(color: subtitleColor, fontSize: 12.5, fontWeight: FontWeight.w500, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompareMiniBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color subtitleColor;

  const _CompareMiniBox({required this.label, required this.value, required this.color, required this.subtitleColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.13)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: subtitleColor, fontSize: 10.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

class _RiskTrendChart extends StatelessWidget {
  final List<FlSpot> spots;
  final List<RiskHistoryEntry> history;
  final double maxX;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color subtitleColor;

  const _RiskTrendChart({
    required this.spots,
    required this.history,
    required this.maxX,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final chartHeight = (w * 0.62).clamp(220.0, 340.0);
    final chartWidth = spots.length <= 1 ? w - 40 : ((spots.length - 1) * 64 + 70).clamp(w - 40, 1400).toDouble();
    final shouldScroll = chartWidth > w - 40;

    final chart = SizedBox(
      width: shouldScroll ? chartWidth : double.infinity,
      height: chartHeight,
      child: spots.isEmpty
          ? _ChartEmptyState(icon: Icons.show_chart_rounded, text: 'No prediction data yet', subtitleColor: subtitleColor)
          : Padding(
        padding: const EdgeInsets.only(left: 6, right: 24, top: 10, bottom: 6),
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: maxX,
            minY: -0.2,
            maxY: 2.2,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: 1,
              getDrawingHorizontalLine: (value) => FlLine(color: (isDark ? Colors.white : Colors.black).withOpacity(0.06), strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 56,
                  interval: 1,
                  getTitlesWidget: (val, meta) {
                    if (val == 0) return const _AxisLabel(text: 'LOW', color: Colors.green);
                    if (val == 1) return const _AxisLabel(text: 'MED', color: Colors.orange);
                    if (val == 2) return const _AxisLabel(text: 'HIGH', color: Colors.redAccent);
                    return const SizedBox.shrink();
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 42,
                  interval: history.length <= 5 ? 1 : (history.length / 5).ceilToDouble(),
                  getTitlesWidget: (value, meta) {
                    final index = value.round();
                    if (index < 0 || index >= history.length) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        DateFormat('dd MMM\nHH:mm').format(history[index].createdAt),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 10, color: subtitleColor, fontWeight: FontWeight.w500),
                      ),
                    );
                  },
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              enabled: true,
              touchTooltipData: LineTouchTooltipData(
                tooltipRoundedRadius: 12,
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItems: (touchedSpots) {
                  return touchedSpots.map((s) {
                    final index = s.x.round();
                    final dt = index >= 0 && index < history.length ? history[index].createdAt : DateTime.now();
                    final level = s.y < 0.5 ? 'Low' : (s.y < 1.5 ? 'Medium' : 'High');
                    final color = s.y < 0.5 ? Colors.green : (s.y < 1.5 ? Colors.orange : Colors.redAccent);
                    return LineTooltipItem(
                      '${DateFormat('dd MMM yyyy, HH:mm').format(dt)}\n$level Risk',
                      TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12),
                    );
                  }).toList();
                },
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                curveSmoothness: 0.28,
                barWidth: 3,
                color: AppColors.medicalTeal,
                isStrokeCapRound: true,
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.medicalTeal.withOpacity(isDark ? 0.26 : 0.20),
                      AppColors.medicalTeal.withOpacity(isDark ? 0.10 : 0.08),
                      AppColors.medicalTeal.withOpacity(0.01),
                    ],
                  ),
                ),
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, barData, index) {
                    final c = spot.y < 0.5 ? Colors.green : (spot.y < 1.5 ? Colors.orange : Colors.redAccent);
                    return FlDotCirclePainter(
                      radius: 4.8,
                      color: c,
                      strokeWidth: 2.5,
                      strokeColor: isDark ? AppColors.darkSurface : Colors.white,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(isDark: isDark, cardColor: cardColor, borderColor: borderColor),
      child: shouldScroll
          ? SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.only(right: 14), child: chart)
          : chart,
    );
  }
}

class _AxisLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _AxisLabel({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
    );
  }
}

class _RiskPercentageChart extends StatelessWidget {
  final List<RiskHistoryEntry> history;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color subtitleColor;

  const _RiskPercentageChart({
    required this.history,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.subtitleColor,
  });

  Color _barColor(String level) {
    switch (level.trim().toLowerCase()) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'high':
        return Colors.redAccent;
      default:
        return AppColors.medicalTeal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final chartHeight = (w * 0.62).clamp(230.0, 330.0);
    final chartWidth = history.isEmpty ? w - 40 : (history.length * 58).clamp(w - 40, 1200).toDouble();
    final shouldScroll = chartWidth > w - 40;

    final chart = SizedBox(
      width: shouldScroll ? chartWidth : double.infinity,
      height: chartHeight,
      child: history.isEmpty
          ? _ChartEmptyState(icon: Icons.bar_chart_rounded, text: 'No percentage data yet', subtitleColor: subtitleColor)
          : Padding(
        padding: const EdgeInsets.only(left: 2, right: 14, top: 12, bottom: 6),
        child: BarChart(
          BarChartData(
            minY: 0,
            maxY: 100,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: 25,
              getDrawingHorizontalLine: (value) => FlLine(color: (isDark ? Colors.white : Colors.black).withOpacity(0.06), strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            barTouchData: BarTouchData(
              enabled: true,
              touchTooltipData: BarTouchTooltipData(
                tooltipRoundedRadius: 12,
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  if (groupIndex < 0 || groupIndex >= history.length) return null;
                  final e = history[groupIndex];
                  return BarTooltipItem(
                    '${DateFormat('dd MMM yyyy, HH:mm').format(e.createdAt)}\n${e.confidencePercent.toStringAsFixed(0)}% ASD chance',
                    TextStyle(color: _barColor(e.riskLevel), fontWeight: FontWeight.w800, fontSize: 12),
                  );
                },
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 42,
                  interval: 25,
                  getTitlesWidget: (value, meta) {
                    if (value % 25 != 0) return const SizedBox.shrink();
                    return Text('${value.toInt()}%', style: TextStyle(color: subtitleColor, fontSize: 10, fontWeight: FontWeight.w700));
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 36,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index < 0 || index >= history.length) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('${index + 1}', style: TextStyle(color: subtitleColor, fontSize: 10, fontWeight: FontWeight.w700)),
                    );
                  },
                ),
              ),
            ),
            barGroups: List.generate(history.length, (index) {
              final e = history[index];
              final percent = e.confidencePercent.clamp(0, 100).toDouble();
              final color = _barColor(e.riskLevel);
              return BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    toY: percent,
                    width: 22,
                    color: color,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                    backDrawRodData: BackgroundBarChartRodData(show: true, toY: 100, color: color.withOpacity(0.08)),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(isDark: isDark, cardColor: cardColor, borderColor: borderColor),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              _LegendDot(color: Colors.green, label: 'Low'),
              SizedBox(width: 10),
              _LegendDot(color: Colors.orange, label: 'Medium'),
              SizedBox(width: 10),
              _LegendDot(color: Colors.redAccent, label: 'High'),
            ],
          ),
          const SizedBox(height: 10),
          shouldScroll ? SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.only(right: 14), child: chart) : chart,
        ],
      ),
    );
  }
}

class _RiskLevelCountChart extends StatelessWidget {
  final int lowCount;
  final int mediumCount;
  final int highCount;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color subtitleColor;

  const _RiskLevelCountChart({
    required this.lowCount,
    required this.mediumCount,
    required this.highCount,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    final total = lowCount + mediumCount + highCount;
    final maxCount = [lowCount, mediumCount, highCount].fold<int>(0, (p, c) => c > p ? c : p);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(isDark: isDark, cardColor: cardColor, borderColor: borderColor),
      child: total == 0
          ? _ChartEmptyState(icon: Icons.stacked_bar_chart_rounded, text: 'No risk count data yet', subtitleColor: subtitleColor)
          : Column(
        children: [
          SizedBox(
            height: 235,
            child: BarChart(
              BarChartData(
                minY: 0,
                maxY: maxCount <= 1 ? 2 : (maxCount + 1).toDouble(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (value) => FlLine(color: (isDark ? Colors.white : Colors.black).withOpacity(0.06), strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    tooltipRoundedRadius: 12,
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final labels = ['Low', 'Medium', 'High'];
                      final colors = [Colors.green, Colors.orange, Colors.redAccent];
                      return BarTooltipItem(
                        '${labels[group.x.toInt()]} Risk\n${rod.toY.toInt()} checks',
                        TextStyle(color: colors[group.x.toInt()], fontWeight: FontWeight.w800, fontSize: 12),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 34,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        if (value % 1 != 0) return const SizedBox.shrink();
                        return Text(value.toInt().toString(), style: TextStyle(color: subtitleColor, fontSize: 10, fontWeight: FontWeight.w700));
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      getTitlesWidget: (value, meta) {
                        final labels = ['Low', 'Med', 'High'];
                        final index = value.toInt();
                        if (index < 0 || index >= labels.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(labels[index], style: TextStyle(color: subtitleColor, fontSize: 11, fontWeight: FontWeight.w800)),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  _countGroup(0, lowCount, Colors.green),
                  _countGroup(1, mediumCount, Colors.orange),
                  _countGroup(2, highCount, Colors.redAccent),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _RiskCountMiniCard(title: 'Low', value: lowCount, color: Colors.green, subtitleColor: subtitleColor)),
              const SizedBox(width: 10),
              Expanded(child: _RiskCountMiniCard(title: 'Medium', value: mediumCount, color: Colors.orange, subtitleColor: subtitleColor)),
              const SizedBox(width: 10),
              Expanded(child: _RiskCountMiniCard(title: 'High', value: highCount, color: Colors.redAccent, subtitleColor: subtitleColor)),
            ],
          ),
        ],
      ),
    );
  }

  BarChartGroupData _countGroup(int x, int count, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: count.toDouble(),
          width: 34,
          color: color,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
          backDrawRodData: BackgroundBarChartRodData(
            show: true,
            toY: count <= 1 ? 2 : (count + 1).toDouble(),
            color: color.withOpacity(0.08),
          ),
        ),
      ],
    );
  }
}

class _RiskCountMiniCard extends StatelessWidget {
  final String title;
  final int value;
  final Color color;
  final Color subtitleColor;

  const _RiskCountMiniCard({required this.title, required this.value, required this.color, required this.subtitleColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.14)),
      ),
      child: Column(
        children: [
          Text(value.toString(), style: TextStyle(color: color, fontSize: 19, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: subtitleColor, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(height: 8, width: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _ChartEmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color subtitleColor;

  const _ChartEmptyState({required this.icon, required this.text, required this.subtitleColor});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(color: AppColors.medicalTeal.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
            child: Icon(icon, color: AppColors.medicalTeal, size: 30),
          ),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, style: TextStyle(color: subtitleColor, fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;

  const _EmptyStateCard({
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: _cardDecoration(isDark: isDark, cardColor: cardColor, borderColor: borderColor),
      child: Column(
        children: [
          Container(
            height: 62,
            width: 62,
            decoration: BoxDecoration(color: AppColors.medicalTeal.withOpacity(0.12), borderRadius: BorderRadius.circular(22)),
            child: const Icon(Icons.insights_rounded, color: AppColors.medicalTeal, size: 32),
          ),
          const SizedBox(height: 16),
          Text('No progress history yet', textAlign: TextAlign.center, style: TextStyle(color: titleColor, fontSize: 16, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(
            'Run an assessment or complete AutiBuddy games to generate progress records.',
            textAlign: TextAlign.center,
            style: TextStyle(color: subtitleColor, fontSize: 13, fontWeight: FontWeight.w500, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final RiskHistoryEntry entry;
  final String riskLabel;
  final Color riskColor;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;

  const _HistoryTile({
    required this.entry,
    required this.riskLabel,
    required this.riskColor,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    final dateText = DateFormat('dd MMM yyyy').format(entry.createdAt);
    final timeText = DateFormat('hh:mm a').format(entry.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(isDark: isDark, cardColor: cardColor, borderColor: borderColor, radius: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(color: riskColor.withOpacity(0.12), borderRadius: BorderRadius.circular(18)),
            child: Icon(Icons.insights_rounded, color: riskColor, size: 27),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$riskLabel Risk', style: TextStyle(fontWeight: FontWeight.w900, color: titleColor, fontSize: 15)),
                const SizedBox(height: 5),
                Text(
                  entry.note.isEmpty ? 'No note added' : entry.note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: subtitleColor, fontSize: 12.5, height: 1.35, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MiniBadge(icon: Icons.calendar_today_rounded, label: dateText, color: AppColors.medicalTeal),
                    _MiniBadge(icon: Icons.access_time_rounded, label: timeText, color: AppColors.medicalTeal),
                    _MiniBadge(icon: Icons.verified_rounded, label: '${entry.confidencePercent.toStringAsFixed(0)}% ASD chance', color: riskColor),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MiniBadge({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(color: color.withOpacity(0.11), borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _GameProgressSection extends StatelessWidget {
  final List<GameHistoryEntry> games;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;

  const _GameProgressSection({
    required this.games,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
  });

  int get totalStars => games.fold<int>(0, (sum, e) => sum + e.stars);

  double get averageScore {
    if (games.isEmpty) return 0;
    final total = games.fold<double>(0, (sum, e) => sum + e.scorePercent);
    return total / games.length;
  }

  String _gameDisplayName(GameHistoryEntry entry) {
    final gameName = entry.gameName.trim();
    if (gameName.isNotEmpty) return gameName;

    final skillType = entry.skillType.trim();
    if (skillType.isNotEmpty) return skillType;

    return 'Unknown Game';
  }

  String get mostPracticedSkill {
    if (games.isEmpty) return '--';

    final counts = <String, int>{};
    for (final e in games) {
      final gameName = _gameDisplayName(e);
      counts[gameName] = (counts[gameName] ?? 0) + 1;
    }

    final sorted = counts.entries.toList()
      ..sort((a, b) {
        final countCompare = b.value.compareTo(a.value);
        if (countCompare != 0) return countCompare;
        return a.key.toLowerCase().compareTo(b.key.toLowerCase());
      });

    return sorted.first.key;
  }

  String get needsPractice {
    if (games.isEmpty) return '--';

    final gameScores = <String, List<double>>{};

    for (final e in games) {
      final gameName = _gameDisplayName(e);
      gameScores.putIfAbsent(gameName, () => []);
      gameScores[gameName]!.add(e.scorePercent.clamp(0, 100).toDouble());
    }

    final averages = gameScores.entries.map((entry) {
      final avg = entry.value.fold<double>(0, (sum, v) => sum + v) / entry.value.length;
      return MapEntry(entry.key, avg);
    }).toList()
      ..sort((a, b) {
        final scoreCompare = a.value.compareTo(b.value);
        if (scoreCompare != 0) return scoreCompare;
        return a.key.toLowerCase().compareTo(b.key.toLowerCase());
      });

    return averages.first.key;
  }

  @override
  Widget build(BuildContext context) {
    if (games.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: _cardDecoration(isDark: isDark, cardColor: cardColor, borderColor: borderColor),
        child: Column(
          children: [
            Container(
              height: 62,
              width: 62,
              decoration: BoxDecoration(color: AppColors.medicalTeal.withOpacity(0.12), borderRadius: BorderRadius.circular(22)),
              child: const Icon(Icons.sports_esports_rounded, color: AppColors.medicalTeal, size: 32),
            ),
            const SizedBox(height: 16),
            Text('No game progress yet', textAlign: TextAlign.center, style: TextStyle(color: titleColor, fontSize: 16, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(
              'When the child completes AutiBuddy games, stars, scores and practiced skills will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: subtitleColor, fontSize: 13, fontWeight: FontWeight.w500, height: 1.4),
            ),
          ],
        ),
      );
    }

    final recentGames = games.take(4).toList();

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _GameStatCard(
                title: 'Games Played',
                value: games.length.toString(),
                icon: Icons.extension_rounded,
                color: AppColors.medicalTeal,
                isDark: isDark,
                cardColor: cardColor,
                borderColor: borderColor,
                titleColor: titleColor,
                subtitleColor: subtitleColor,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _GameStatCard(
                title: 'Total Stars',
                value: '$totalStars ⭐',
                icon: Icons.star_rounded,
                color: Colors.amber,
                isDark: isDark,
                cardColor: cardColor,
                borderColor: borderColor,
                titleColor: titleColor,
                subtitleColor: subtitleColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _GameStatCard(
                title: 'Average Score',
                value: '${averageScore.toStringAsFixed(0)}%',
                icon: Icons.speed_rounded,
                color: Colors.green,
                isDark: isDark,
                cardColor: cardColor,
                borderColor: borderColor,
                titleColor: titleColor,
                subtitleColor: subtitleColor,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _GameStatCard(
                title: 'Needs Practice',
                value: needsPractice,
                icon: Icons.psychology_rounded,
                color: Colors.orange,
                isDark: isDark,
                cardColor: cardColor,
                borderColor: borderColor,
                titleColor: titleColor,
                subtitleColor: subtitleColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: _cardDecoration(isDark: isDark, cardColor: cardColor, borderColor: borderColor),
          child: Row(
            children: [
              Container(
                height: 54,
                width: 54,
                decoration: BoxDecoration(color: AppColors.medicalTeal.withOpacity(0.12), borderRadius: BorderRadius.circular(18)),
                child: const Icon(Icons.school_rounded, color: AppColors.medicalTeal, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Most Played Game', style: TextStyle(color: subtitleColor, fontSize: 12.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(mostPracticedSkill, maxLines: 2, overflow: TextOverflow.visible, style: TextStyle(color: titleColor, fontSize: 18, fontWeight: FontWeight.w900, height: 1.2)),
                    const SizedBox(height: 6),
                    Text(
                      'This shows which game activity the child has played the most.',
                      style: TextStyle(color: subtitleColor, fontSize: 12.5, fontWeight: FontWeight.w500, height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...recentGames.map(
              (e) => _RecentGameTile(
            entry: e,
            isDark: isDark,
            cardColor: cardColor,
            borderColor: borderColor,
            titleColor: titleColor,
            subtitleColor: subtitleColor,
          ),
        ),
      ],
    );
  }
}

class _GameStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;

  const _GameStatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 142),
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(isDark: isDark, cardColor: cardColor, borderColor: borderColor, radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 14),
          Text(title, maxLines: 2, overflow: TextOverflow.visible, softWrap: true, style: TextStyle(color: subtitleColor, fontSize: 12, fontWeight: FontWeight.w600, height: 1.25)),
          const SizedBox(height: 5),
          Text(value, maxLines: 2, overflow: TextOverflow.visible, softWrap: true, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: titleColor, height: 1.15)),
        ],
      ),
    );
  }
}

class _RecentGameTile extends StatelessWidget {
  final GameHistoryEntry entry;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;

  const _RecentGameTile({
    required this.entry,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
  });

  Color _scoreColor(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 50) return Colors.orange;
    return Colors.redAccent;
  }

  @override
  Widget build(BuildContext context) {
    final scoreColor = _scoreColor(entry.scorePercent);
    final dateText = DateFormat('dd MMM yyyy').format(entry.createdAt);
    final timeText = DateFormat('hh:mm a').format(entry.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(isDark: isDark, cardColor: cardColor, borderColor: borderColor, radius: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(color: scoreColor.withOpacity(0.12), borderRadius: BorderRadius.circular(18)),
            child: Icon(Icons.sports_esports_rounded, color: scoreColor, size: 27),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.gameName, maxLines: 2, overflow: TextOverflow.visible, style: TextStyle(fontWeight: FontWeight.w900, color: titleColor, fontSize: 15, height: 1.2)),
                const SizedBox(height: 5),
                Text(entry.skillType, maxLines: 2, overflow: TextOverflow.visible, style: TextStyle(color: subtitleColor, fontSize: 12.5, height: 1.35, fontWeight: FontWeight.w500)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MiniBadge(icon: Icons.star_rounded, label: '${entry.stars} stars', color: Colors.amber),
                    _MiniBadge(icon: Icons.speed_rounded, label: '${entry.scorePercent.toStringAsFixed(0)}%', color: scoreColor),
                    _MiniBadge(icon: Icons.check_circle_rounded, label: '${entry.correctAnswers}/${entry.totalQuestions}', color: AppColors.medicalTeal),
                    _MiniBadge(icon: Icons.calendar_today_rounded, label: dateText, color: AppColors.medicalTeal),
                    _MiniBadge(icon: Icons.access_time_rounded, label: timeText, color: AppColors.medicalTeal),
                  ],
                ),
                if (entry.note.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(entry.note, maxLines: 2, overflow: TextOverflow.visible, style: TextStyle(color: subtitleColor, fontSize: 12, height: 1.35, fontWeight: FontWeight.w500)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
