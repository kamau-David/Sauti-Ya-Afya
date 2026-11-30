import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'report.dart';

// These come from env.json when you start the app (see README). Only the
// PUBLISHABLE key belongs here, never the secret key.
const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (_supabaseUrl.isEmpty || _supabaseKey.isEmpty) {
    runApp(const _MessageApp(
      'Missing Supabase settings.\n\nStart the app with:\n'
      'flutter run -d chrome --dart-define-from-file=env.json',
    ));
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
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
      ),
      home: const ReportsPage(),
    );
  }
}

/// Step 1: prove the connection by listing the newest reports, live.
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  // A realtime stream: new rows saved by the bot appear without a refresh.
  late final Stream<List<Report>> _reports = Supabase.instance.client
      .from('reports')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .limit(100)
      .map((rows) => rows.map(Report.fromMap).toList());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sauti ya Afya: live reports')),
      body: StreamBuilder<List<Report>>(
        stream: _reports,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _Centered('Could not load reports:\n${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final reports = snapshot.data!;
          if (reports.isEmpty) {
            return const _Centered('No reports yet. Send the bot a message with a town.');
          }
          return ListView.separated(
            itemCount: reports.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) => _ReportTile(report: reports[i]),
          );
        },
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final details = [
      report.ageGroup ?? 'unknown age',
      report.inputType,
      _formatTime(report.createdAt),
      if (report.isSynthetic) 'test data',
    ].join(' • ');

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: _urgencyColor(report.urgency),
        child: Text(
          (report.urgency ?? '?').substring(0, 1).toUpperCase(),
          style: const TextStyle(color: Colors.white),
        ),
      ),
      title: Text('${report.area ?? 'Unknown town'}: ${report.symptoms.join(', ')}'),
      subtitle: Text(details),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(text, textAlign: TextAlign.center),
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
      home: Scaffold(body: _Centered(message)),
    );
  }
}

Color _urgencyColor(String? urgency) {
  switch (urgency) {
    case 'high':
      return Colors.red.shade700;
    case 'medium':
      return Colors.orange.shade800;
    case 'low':
      return Colors.green.shade700;
    default:
      return Colors.grey;
  }
}

String _formatTime(DateTime t) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.day} ${months[t.month - 1]}, ${two(t.hour)}:${two(t.minute)}';
}