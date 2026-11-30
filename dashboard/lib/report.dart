/// One anonymous report, as stored in the Supabase `reports` table.
class Report {
  const Report({
    required this.id,
    required this.createdAt,
    required this.inputType,
    required this.symptoms,
    required this.isSynthetic,
    this.ageGroup,
    this.area,
    this.latitude,
    this.longitude,
    this.urgency,
  });

  final String id;
  final DateTime createdAt; // already converted to the viewer's local time
  final String inputType; // 'voice' or 'text'
  final List<String> symptoms;
  final String? ageGroup;
  final String? area;
  final double? latitude;
  final double? longitude;
  final String? urgency; // 'low', 'medium' or 'high'
  final bool isSynthetic;

  factory Report.fromMap(Map<String, dynamic> map) {
    return Report(
      id: map['id'] as String,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      inputType: (map['input_type'] as String?) ?? 'text',
      symptoms: ((map['symptoms'] as List<dynamic>?) ?? const [])
          .map((s) => s.toString())
          .toList(),
      ageGroup: map['age_group'] as String?,
      area: map['area'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      urgency: map['urgency'] as String?,
      isSynthetic: (map['is_synthetic'] as bool?) ?? false,
    );
  }
}