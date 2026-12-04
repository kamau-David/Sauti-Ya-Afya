import 'package:latlong2/latlong.dart';

import 'report.dart';

/// Alert rule: this many reports of the same symptom from one town inside the
/// window raise an outbreak signal.
const clusterThreshold = 5;
const clusterWindow = Duration(hours: 72);

class Cluster {
  const Cluster({
    required this.area,
    required this.symptoms,
    required this.count,
    required this.center,
  });

  final String area;
  final List<String>
  symptoms; // the symptoms over the threshold, most common first
  final int count; // reports of the most common symptom
  final LatLng? center; // average position of the town's recent reports
}

class Stats {
  const Stats({
    required this.total,
    required this.reports24h,
    required this.urgent24h,
    required this.towns24h,
    required this.voicePercent,
    required this.topSymptoms,
    required this.clusters,
  });

  final int total;
  final int reports24h;
  final int urgent24h;
  final int towns24h;
  final int voicePercent; // share of all loaded reports sent as voice notes
  final List<MapEntry<String, int>> topSymptoms; // last 72 hours
  final List<Cluster> clusters;
}

Stats computeStats(List<Report> reports, DateTime now) {
  final since24 = now.subtract(const Duration(hours: 24));
  final since72 = now.subtract(clusterWindow);

  var reports24h = 0;
  var urgent24h = 0;
  var voice = 0;
  final towns24h = <String>{};
  final symptomCounts = <String, int>{};
  final byArea = <String, Map<String, int>>{};

  for (final r in reports) {
    if (r.inputType == 'voice') voice++;

    if (r.createdAt.isAfter(since24)) {
      reports24h++;
      if (r.urgency == 'high') urgent24h++;
      final area = r.area;
      if (area != null) towns24h.add(area);
    }

    if (r.createdAt.isAfter(since72)) {
      final area = r.area;
      for (final s in r.symptoms.toSet()) {
        if (s == 'other') continue;
        symptomCounts[s] = (symptomCounts[s] ?? 0) + 1;
        if (area != null) {
          final perArea = byArea.putIfAbsent(area, () => <String, int>{});
          perArea[s] = (perArea[s] ?? 0) + 1;
        }
      }
    }
  }

  final clusters = <Cluster>[];
  byArea.forEach((area, counts) {
    final hot =
        counts.entries.where((e) => e.value >= clusterThreshold).toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    if (hot.isEmpty) return;
    clusters.add(
      Cluster(
        area: area,
        symptoms: hot.take(2).map((e) => e.key).toList(),
        count: hot.first.value,
        center: _centerOf(reports, area, since72),
      ),
    );
  });
  clusters.sort((a, b) => b.count.compareTo(a.count));

  final top = symptomCounts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  return Stats(
    total: reports.length,
    reports24h: reports24h,
    urgent24h: urgent24h,
    towns24h: towns24h.length,
    voicePercent: reports.isEmpty ? 0 : (voice * 100 / reports.length).round(),
    topSymptoms: top.take(5).toList(),
    clusters: clusters,
  );
}

LatLng? _centerOf(List<Report> reports, String area, DateTime since) {
  var lat = 0.0;
  var lon = 0.0;
  var n = 0;
  for (final r in reports) {
    if (r.area == area &&
        r.latitude != null &&
        r.longitude != null &&
        r.createdAt.isAfter(since)) {
      lat += r.latitude!;
      lon += r.longitude!;
      n++;
    }
  }
  if (n == 0) return null;
  return LatLng(lat / n, lon / n);
}

String timeAgo(DateTime t, DateTime now) {
  final d = now.difference(t);
  if (d.inSeconds < 45) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}
