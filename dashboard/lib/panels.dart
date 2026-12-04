import 'package:flutter/material.dart';

import 'analytics.dart';
import 'report.dart';
import 'theme.dart';

/// The narrow column beside the map. It reads like a health bulletin: a
/// summary sentence, any outbreak alerts, the most reported symptoms, and a
/// ledger of the latest reports. Hairline rules separate the parts, not boxes.
class Ledger extends StatelessWidget {
  const Ledger({
    super.key,
    required this.stats,
    required this.reports,
    required this.now,
    required this.selectedId,
    required this.onSelect,
    required this.onShowCluster,
    required this.loaded,
    required this.error,
  });

  final Stats stats;
  final List<Report> reports;
  final DateTime now;
  final String? selectedId;
  final ValueChanged<Report> onSelect;
  final ValueChanged<Cluster> onShowCluster;
  final bool loaded;
  final Object? error;

  @override
  Widget build(BuildContext context) {
    final connected = loaded && error == null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Masthead(
            connected: connected,
            hasTestData: reports.any((r) => r.isSynthetic),
          ),
          const SizedBox(height: 26),
          if (error != null) ...[
            _ErrorBlock(error: error!),
            const SizedBox(height: 20),
          ],
          SituationSummary(stats: stats, loaded: loaded),
          const SizedBox(height: 20),
          AlertSection(clusters: stats.clusters, onShow: onShowCluster),
          const SizedBox(height: 28),
          const _Rule(),
          const SizedBox(height: 22),
          SymptomLedger(top: stats.topSymptoms),
          const SizedBox(height: 28),
          const _Rule(),
          const SizedBox(height: 22),
          LatestReports(
            reports: reports,
            now: now,
            selectedId: selectedId,
            onSelect: onSelect,
          ),
          const SizedBox(height: 28),
          Text(
            'Reports are anonymous. No names, phone numbers or messages are stored. '
            'Test data is made up. This is not a medical tool.',
            style: sans(size: 12, color: Pal.slate),
          ),
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: Pal.rule);
  }
}

class Masthead extends StatelessWidget {
  const Masthead({super.key, required this.connected, required this.hasTestData});

  final bool connected;
  final bool hasTestData;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const WaveMark(),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sauti ya Afya', style: serif(size: 30, height: 1.1)),
              const SizedBox(height: 4),
              Text(
                'Outbreak early warning from voice notes',
                style: sans(size: 14, color: Pal.slate),
              ),
              if (hasTestData) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0x33E59A0B),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text('Showing test data', style: sans(size: 12, bold: true)),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PulsingDot(color: connected ? Pal.cobalt : Pal.urgent, size: 7),
              const SizedBox(width: 4),
              Text(
                connected ? 'Live' : 'Offline',
                style: sans(size: 13, bold: true),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Five bars of different heights: a sound wave, the logo mark.
class WaveMark extends StatelessWidget {
  const WaveMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (final h in const [12.0, 24.0, 38.0, 22.0, 10.0])
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: Container(
              width: 5,
              height: h,
              decoration: BoxDecoration(
                color: Pal.cobalt,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
      ],
    );
  }
}

class PulsingDot extends StatefulWidget {
  const PulsingDot({super.key, required this.color, this.size = 8});

  final Color color;
  final double size;

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 2.4,
      height: s * 2.4,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final ring = s + s * 1.4 * t;
          return Stack(
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: 1 - t,
                child: Container(
                  width: ring,
                  height: ring,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: widget.color, width: 1.5),
                  ),
                ),
              ),
              Container(
                width: s,
                height: s,
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The numbers, written as a sentence: easy to read out loud in a pitch.
class SituationSummary extends StatelessWidget {
  const SituationSummary({super.key, required this.stats, required this.loaded});

  final Stats stats;
  final bool loaded;

  @override
  Widget build(BuildContext context) {
    if (!loaded) {
      return Text(
        'Connecting to live reports',
        style: serif(size: 24, weight: FontWeight.w500, color: Pal.slate, height: 1.25),
      );
    }
    if (stats.total == 0) {
      return Text(
        'No reports yet. Send the bot a voice note or a text that includes your town.',
        style: serif(size: 24, weight: FontWeight.w500, height: 1.25),
      );
    }

    final plain = serif(size: 25, weight: FontWeight.w500, height: 1.25);
    final strong = serif(size: 25, weight: FontWeight.w700, height: 1.25);

    final Widget sentence;
    if (stats.reports24h == 0) {
      sentence = Text('No reports in the last 24 hours.', style: plain);
    } else {
      sentence = Text.rich(
        TextSpan(
          style: plain,
          children: [
            TextSpan(text: '${stats.reports24h}', style: strong),
            TextSpan(text: stats.reports24h == 1 ? ' report' : ' reports'),
            const TextSpan(text: ' in the last 24 hours. '),
            TextSpan(text: '${stats.urgent24h}', style: strong),
            const TextSpan(text: ' urgent, from '),
            TextSpan(text: '${stats.towns24h}', style: strong),
            TextSpan(text: stats.towns24h == 1 ? ' town.' : ' towns.'),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sentence,
        const SizedBox(height: 8),
        Text(
          '${stats.voicePercent}% of all reports arrived as voice notes.',
          style: sans(size: 14, color: Pal.slate),
        ),
      ],
    );
  }
}

class AlertSection extends StatelessWidget {
  const AlertSection({super.key, required this.clusters, required this.onShow});

  final List<Cluster> clusters;
  final ValueChanged<Cluster> onShow;

  @override
  Widget build(BuildContext context) {
    if (clusters.isEmpty) {
      return Text(
        'No outbreak signals right now. An alert appears when $clusterThreshold or '
        'more similar reports come from one town within 72 hours.',
        style: sans(size: 14, color: Pal.slate),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final c in clusters.take(3))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ClusterBlock(cluster: c, onShow: () => onShow(c)),
          ),
      ],
    );
  }
}

class _ClusterBlock extends StatelessWidget {
  const _ClusterBlock({required this.cluster, required this.onShow});

  final Cluster cluster;
  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) {
    final what = cluster.symptoms.join(' and ');
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
      decoration: const BoxDecoration(
        color: Pal.urgentSoft,
        border: Border(left: BorderSide(color: Pal.urgent, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Possible outbreak in ${cluster.area}', style: serif(size: 21)),
          const SizedBox(height: 4),
          Text(
            '${cluster.count} reports of $what in the last 72 hours.',
            style: sans(size: 15),
          ),
          if (cluster.center != null)
            TextButton(
              onPressed: onShow,
              style: TextButton.styleFrom(
                foregroundColor: Pal.cobalt,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 36),
                alignment: Alignment.centerLeft,
              ),
              child: Text(
                'Show on map',
                style: sans(size: 14, bold: true, color: Pal.cobalt),
              ),
            )
          else
            const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: const BoxDecoration(
        color: Pal.urgentSoft,
        border: Border(left: BorderSide(color: Pal.urgent, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Live data is not loading', style: serif(size: 19)),
          const SizedBox(height: 4),
          Text(
            'Check the internet connection and the Supabase settings. Details: $error',
            style: sans(size: 13),
          ),
        ],
      ),
    );
  }
}

class SymptomLedger extends StatelessWidget {
  const SymptomLedger({super.key, required this.top});

  final List<MapEntry<String, int>> top;

  @override
  Widget build(BuildContext context) {
    final most = top.isEmpty ? 1 : top.first.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Most reported symptoms', style: sans(size: 16, bold: true)),
        const SizedBox(height: 2),
        Text('Last 72 hours', style: sans(size: 12, color: Pal.slate)),
        const SizedBox(height: 8),
        if (top.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Nothing reported in this window yet.',
              style: sans(size: 14, color: Pal.slate),
            ),
          )
        else
          for (final e in top)
            _SymptomRow(label: capitalize(e.key), count: e.value, fraction: e.value / most),
      ],
    );
  }
}

class _SymptomRow extends StatelessWidget {
  const _SymptomRow({
    required this.label,
    required this.count,
    required this.fraction,
  });

  final String label;
  final int count;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: sans(size: 15))),
              Text('$count', style: sans(size: 15, bold: true)),
            ],
          ),
          const SizedBox(height: 5),
          LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  Container(width: constraints.maxWidth, height: 3, color: Pal.rule),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOut,
                    width: constraints.maxWidth * fraction,
                    height: 3,
                    color: Pal.ink,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class LatestReports extends StatelessWidget {
  const LatestReports({
    super.key,
    required this.reports,
    required this.now,
    required this.selectedId,
    required this.onSelect,
    this.limit = 15,
  });

  final List<Report> reports;
  final DateTime now;
  final String? selectedId;
  final ValueChanged<Report> onSelect;
  final int limit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: Text('Latest reports', style: sans(size: 16, bold: true))),
            Text(
              '${reports.length} in total',
              style: sans(size: 12, color: Pal.slate),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const _Rule(),
        if (reports.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              'Reports appear here as soon as they arrive.',
              style: sans(size: 14, color: Pal.slate),
            ),
          )
        else
          for (final r in reports.take(limit))
            _ReportRow(
              report: r,
              now: now,
              selected: r.id == selectedId,
              onTap: () => onSelect(r),
            ),
      ],
    );
  }
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({
    required this.report,
    required this.now,
    required this.selected,
    required this.onTap,
  });

  final Report report;
  final DateTime now;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final meta = [
      ageLabel(report.ageGroup),
      report.inputType == 'voice' ? 'voice note' : 'text message',
      if (report.isSynthetic) 'test data',
    ].join(', ');

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 12, 4, 12),
          decoration: BoxDecoration(
            color: selected ? Pal.cobaltSoft : null,
            border: Border(
              left: BorderSide(
                color: selected ? Pal.cobalt : Colors.transparent,
                width: 3,
              ),
              bottom: const BorderSide(color: Pal.rule),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  TriageTag(urgency: report.urgency),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      report.area ?? 'Unknown town',
                      style: serif(size: 18),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    timeAgo(report.createdAt, now),
                    style: sans(size: 12, color: Pal.slate),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(joinSymptoms(report.symptoms), style: sans(size: 14)),
              const SizedBox(height: 2),
              Text(meta, style: sans(size: 12, color: Pal.slate)),
            ],
          ),
        ),
      ),
    );
  }
}