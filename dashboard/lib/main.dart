import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'analytics.dart';
import 'map_panel.dart';
import 'panels.dart';
import 'report.dart';
import 'theme.dart';

// These come from env.json when you start the app (see README). Only the
// PUBLISHABLE key belongs here, never the secret key.
const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (_supabaseUrl.isEmpty || _supabaseKey.isEmpty) {
    runApp(
      const _MessageApp(
        'Missing Supabase settings.\n\nStart the app with:\n'
        'flutter run -d chrome --dart-define-from-file=env.json',
      ),
    );
    return;
  }

  await Supabase.initialize(url: _supabaseUrl, anonKey: _supabaseKey);
  runApp(const DashboardApp());
}

class DashboardApp extends StatelessWidget {
  const DashboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sauti ya Afya',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const DashboardPage(),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final MapController _map = MapController();

  StreamSubscription<List<Report>>? _sub;
  Timer? _tick;
  Timer? _toastTimer;

  List<Report> _reports = const [];
  Set<String> _seen = <String>{};
  Object? _error;
  bool _loaded = false;
  bool _didFit = false;
  String? _selectedId;
  Report? _toast;
  bool _toastVisible = false;

  @override
  void initState() {
    super.initState();

    // A realtime stream: new rows saved by the bot appear without a refresh.
    _sub = Supabase.instance.client
        .from('reports')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .limit(300)
        .map((rows) => rows.map(Report.fromMap).toList())
        .listen(_onData, onError: _onError);

    // Re-draw now and then so "3 min ago" and the "new" ripple stay accurate.
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _tick?.cancel();
    _toastTimer?.cancel();
    super.dispose();
  }

  void _onData(List<Report> reports) {
    final now = DateTime.now();

    // Reports we have not seen before (newest first).
    final unseen = _loaded
        ? reports.where((r) => !_seen.contains(r.id)).toList()
        : <Report>[];
    _seen = reports.map((r) => r.id).toSet();

    setState(() {
      _reports = reports;
      _error = null;
      _loaded = true;
    });

    // Announce a genuinely new report, but not a bulk import of old test data.
    if (unseen.isNotEmpty &&
        unseen.length <= 3 &&
        now.difference(unseen.first.createdAt) < const Duration(minutes: 5)) {
      _showToast(unseen.first);
    }

    if (!_didFit && reports.isNotEmpty) {
      _didFit = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fitView();
      });
    }
  }

  void _onError(Object error, StackTrace stackTrace) {
    if (!mounted) return;
    setState(() => _error = error);
  }

  void _showToast(Report report) {
    _toastTimer?.cancel();
    setState(() {
      _toast = report;
      _toastVisible = true;
    });
    _toastTimer = Timer(const Duration(seconds: 9), () {
      if (mounted) setState(() => _toastVisible = false);
    });
  }

  // Zoom the map so every report is in view.
  void _fitView() {
    final points = <LatLng>[];
    for (final r in _reports) {
      if (r.latitude != null && r.longitude != null) {
        points.add(LatLng(r.latitude!, r.longitude!));
      }
    }
    if (points.isEmpty) return;

    var minLat = points.first.latitude;
    var maxLat = minLat;
    var minLon = points.first.longitude;
    var maxLon = minLon;
    for (final p in points) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLon = math.min(minLon, p.longitude);
      maxLon = math.max(maxLon, p.longitude);
    }

    final span = math.max(math.max(maxLat - minLat, maxLon - minLon), 0.01);
    final zoom = (math.log(520 / span) / math.ln2).clamp(6.0, 11.5).toDouble();
    _moveMap(LatLng((minLat + maxLat) / 2, (minLon + maxLon) / 2), zoom);
  }

  void _moveMap(LatLng center, double zoom) {
    try {
      _map.move(center, zoom);
    } catch (_) {
      // The map is not on screen yet. Nothing to do.
    }
  }

  void _focusReport(Report r) {
    setState(() => _selectedId = r.id);
    if (r.latitude != null && r.longitude != null) {
      _moveMap(LatLng(r.latitude!, r.longitude!), 10.5);
    }
  }

  void _focusCluster(Cluster c) {
    final center = c.center;
    if (center != null) _moveMap(center, 10);
  }

  void _onToastTap() {
    final r = _toast;
    if (r == null) return;
    setState(() => _toastVisible = false);
    _focusReport(r);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final stats = computeStats(_reports, now);
    final wide = MediaQuery.of(context).size.width >= 960;

    final map = MapPanel(
      reports: _reports,
      clusters: stats.clusters,
      selectedId: _selectedId,
      onSelect: (r) => setState(() => _selectedId = r?.id),
      onFit: _fitView,
      controller: _map,
      now: now,
      loaded: _loaded,
      toastReport: _toast,
      toastVisible: _toastVisible,
      onToastTap: _onToastTap,
    );

    final ledger = Ledger(
      stats: stats,
      reports: _reports,
      now: now,
      selectedId: _selectedId,
      onSelect: _focusReport,
      onShowCluster: _focusCluster,
      loaded: _loaded,
      error: _error,
    );

    // Wide screens: the ledger beside a full-height map. Narrow screens: the
    // map first, then the ledger below it.
    return Scaffold(
      body: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 440,
                  child: Container(
                    color: Pal.paper,
                    child: SingleChildScrollView(child: ledger),
                  ),
                ),
                Container(width: 1, color: Pal.rule),
                Expanded(child: map),
              ],
            )
          : ListView(
              children: [
                SizedBox(height: 400, child: map),
                Container(color: Pal.paper, child: ledger),
              ],
            ),
    );
  }
}

class _MessageApp extends StatelessWidget {
  const _MessageApp(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(message, textAlign: TextAlign.center),
          ),
        ),
      ),
    );
  }
}
