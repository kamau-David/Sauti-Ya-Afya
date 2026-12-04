import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'analytics.dart';
import 'report.dart';
import 'theme.dart';

// Not const: LatLng may not have a const constructor in every version.
final LatLng _kenyaCenter = LatLng(0.2, 37.8);

Report? _find(List<Report> list, String? id) {
  if (id == null) return null;
  for (final r in list) {
    if (r.id == id) return r;
  }
  return null;
}

/// The live map: one pin per report, outbreak zones, and a toast when a new
/// report arrives.
class MapPanel extends StatelessWidget {
  const MapPanel({
    super.key,
    required this.reports,
    required this.clusters,
    required this.selectedId,
    required this.onSelect,
    required this.onFit,
    required this.controller,
    required this.now,
    required this.loaded,
    required this.toastReport,
    required this.toastVisible,
    required this.onToastTap,
  });

  final List<Report> reports;
  final List<Cluster> clusters;
  final String? selectedId;
  final ValueChanged<Report?> onSelect;
  final VoidCallback onFit;
  final MapController controller;
  final DateTime now;
  final bool loaded;
  final Report? toastReport;
  final bool toastVisible;
  final VoidCallback onToastTap;

  @override
  Widget build(BuildContext context) {
    final located = reports
        .where((r) => r.latitude != null && r.longitude != null)
        .toList();

    // Draw order: calm pins first, urgent pins on top, the selected pin last.
    int rank(String? u) => u == 'high' ? 2 : (u == 'medium' ? 1 : 0);
    located.sort((a, b) {
      if (a.id == b.id) return 0;
      if (a.id == selectedId) return 1;
      if (b.id == selectedId) return -1;
      final c = rank(a.urgency).compareTo(rank(b.urgency));
      return c != 0 ? c : a.createdAt.compareTo(b.createdAt);
    });

    final pins = <Marker>[];
    for (final r in located) {
      final age = now.difference(r.createdAt);
      final fresh = age < const Duration(minutes: 3);
      final box = fresh ? 72.0 : 34.0;
      pins.add(
        Marker(
          point: LatLng(r.latitude!, r.longitude!),
          width: box,
          height: box,
          child: PinDot(
            key: ValueKey(r.id),
            urgency: r.urgency,
            recent: age < const Duration(hours: 24),
            fresh: fresh,
            selected: r.id == selectedId,
            onTap: () => onSelect(r),
          ),
        ),
      );
    }

    final zones = <CircleMarker>[];
    final zoneLabels = <Marker>[];
    for (final c in clusters) {
      final center = c.center;
      if (center == null) continue;
      zones.add(
        CircleMarker(
          point: center,
          radius: 8000,
          useRadiusInMeter: true,
          color: Pal.urgentSoft,
          borderColor: Pal.urgent,
          borderStrokeWidth: 2,
        ),
      );
      zoneLabels.add(
        Marker(
          point: center,
          width: 220,
          height: 90,
          child: Align(
            alignment: Alignment.topCenter,
            child: _ZoneLabel(text: '${c.area}: ${c.count} reports'),
          ),
        ),
      );
    }

    final selected = _find(reports, selectedId);

    return Container(
      color: Pal.chalk,
      child: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: controller,
              options: MapOptions(
                initialCenter: _kenyaCenter,
                initialZoom: 6.4,
                minZoom: 5,
                maxZoom: 16,
                backgroundColor: Pal.chalk,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                onTap: (_, __) => onSelect(null),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c', 'd'],
                  userAgentPackageName: 'sauti_dashboard',
                ),
                CircleLayer(circles: zones),
                MarkerLayer(markers: zoneLabels),
                MarkerLayer(markers: pins),
              ],
            ),
          ),

          // A new report arrives: say so, and let the viewer jump to it.
          Positioned(
            top: 16,
            left: 0,
            right: 0,
            child: Center(
              child: toastReport == null
                  ? const SizedBox.shrink()
                  : _Toast(
                      report: toastReport!,
                      visible: toastVisible,
                      onTap: onToastTap,
                    ),
            ),
          ),

          Positioned(
            top: 16,
            right: 16,
            child: _MapButton(
              icon: Icons.center_focus_strong_rounded,
              tooltip: 'Fit all reports',
              onTap: onFit,
            ),
          ),

          if (selected != null)
            Positioned(
              left: 16,
              bottom: 62,
              child: _SelectedCard(
                report: selected,
                now: now,
                onClose: () => onSelect(null),
              ),
            ),

          Positioned(
            left: 16,
            bottom: 16,
            child: _Legend(showZone: zones.isNotEmpty),
          ),

          Positioned(
            right: 8,
            bottom: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              color: Pal.scrim,
              child: Text(
                '© OpenStreetMap contributors © CARTO',
                style: sans(size: 10, color: Pal.slate),
              ),
            ),
          ),

          if (loaded && located.isEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: _Panel(
                    child: Text(
                      'No located reports yet. Send the bot a message that includes your town.',
                      style: sans(size: 14),
                    ),
                  ),
                ),
              ),
            ),

          if (!loaded)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  color: Pal.scrim,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Pal.cobalt,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Connecting to live reports',
                          style: sans(size: 14, color: Pal.slate),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A report pin. Size grows with urgency, and urgent pins carry a "!", so the
/// meaning does not depend on colour alone. A report that has just arrived
/// sends out sound-wave ripples, like a voice note landing on the map.
class PinDot extends StatefulWidget {
  const PinDot({
    super.key,
    required this.urgency,
    required this.recent,
    required this.fresh,
    required this.selected,
    required this.onTap,
  });

  final String? urgency;
  final bool recent; // younger than 24 hours
  final bool fresh; // younger than 3 minutes
  final bool selected;
  final VoidCallback onTap;

  @override
  State<PinDot> createState() => _PinDotState();
}

class _PinDotState extends State<PinDot> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(PinDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  // Start or stop the ripple animation to match the current state.
  void _sync() {
    if (widget.fresh && _c == null) {
      _c = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2200),
      )..repeat();
    } else if (!widget.fresh && _c != null) {
      _c!.dispose();
      _c = null;
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  Widget _ripple(Color color, double core, double t) {
    final size = core + 44 * t;
    return Opacity(
      opacity: (1 - t) * 0.9,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 2),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = urgencyColor(widget.urgency);
    final base = widget.urgency == 'high'
        ? 20.0
        : (widget.urgency == 'medium' ? 15.0 : 12.0);
    final core = widget.recent ? base : base * 0.8;
    final c = _c;

    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        if (c != null)
          IgnorePointer(
            child: AnimatedBuilder(
              animation: c,
              builder: (context, _) {
                return Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    _ripple(color, core, c.value),
                    _ripple(color, core, (c.value + 0.5) % 1.0),
                  ],
                );
              },
            ),
          ),
        if (widget.selected)
          IgnorePointer(
            child: Container(
              width: core + 12,
              height: core + 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Pal.ink, width: 2),
              ),
            ),
          ),
        GestureDetector(
          onTap: widget.onTap,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Container(
              width: core,
              height: core,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: widget.urgency == 'high' && core >= 16
                  ? const Text(
                      '!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _ZoneLabel extends StatelessWidget {
  const _ZoneLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Pal.urgent,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: sans(size: 12, bold: true, color: Colors.white, height: 1.3),
      ),
    );
  }
}

/// Paper-coloured box for things that sit on top of the map.
class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding});

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Pal.paper,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Pal.rule),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: _Panel(
            padding: const EdgeInsets.all(9),
            child: Icon(icon, size: 20, color: Pal.ink),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.showZone});

  final bool showZone;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LegendDot(color: Pal.urgent, size: 14, label: 'Urgent'),
          const SizedBox(width: 14),
          _LegendDot(color: Pal.medium, size: 11, label: 'Medium'),
          const SizedBox(width: 14),
          _LegendDot(color: Pal.low, size: 9, label: 'Low'),
          if (showZone) ...[
            const SizedBox(width: 14),
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Pal.urgentSoft,
                border: Border.all(color: Pal.urgent, width: 1.5),
              ),
            ),
            const SizedBox(width: 6),
            Text('Outbreak zone', style: sans(size: 12)),
          ],
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.size,
    required this.label,
  });

  final Color color;
  final double size;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: sans(size: 12)),
      ],
    );
  }
}

class _SelectedCard extends StatelessWidget {
  const _SelectedCard({
    required this.report,
    required this.now,
    required this.onClose,
  });

  final Report report;
  final DateTime now;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final how = report.inputType == 'voice' ? 'voice note' : 'text message';
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: _Panel(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
                GestureDetector(
                  onTap: onClose,
                  child: const MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: Pal.slate,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(joinSymptoms(report.symptoms), style: sans(size: 14)),
            const SizedBox(height: 2),
            Text(
              '${ageLabel(report.ageGroup)}, $how, ${timeAgo(report.createdAt, now)}',
              style: sans(size: 12, color: Pal.slate),
            ),
          ],
        ),
      ),
    );
  }
}

class _Toast extends StatelessWidget {
  const _Toast({
    required this.report,
    required this.visible,
    required this.onTap,
  });

  final Report report;
  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final voice = report.inputType == 'voice';
    return AnimatedSlide(
      offset: visible ? Offset.zero : const Offset(0, -0.6),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 250),
        child: IgnorePointer(
          ignoring: !visible,
          child: GestureDetector(
            onTap: onTap,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Pal.ink,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      voice
                          ? Icons.mic_rounded
                          : Icons.chat_bubble_outline_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'New ${voice ? 'voice note' : 'message'} from ${report.area ?? 'an unknown town'}',
                          style: sans(
                            size: 14,
                            bold: true,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          joinSymptoms(report.symptoms),
                          style: sans(size: 13, color: const Color(0xFFC9D6D2)),
                        ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    TriageTag(urgency: report.urgency),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
