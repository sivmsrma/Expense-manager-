class SecurityEventModel {
  final int? id;
  final String source; // 'app_lock' | 'device_lock'
  final int attemptCount;
  final String? photoPath;
  final String? note;
  final DateTime capturedAt;
  final bool acknowledged;

  SecurityEventModel({
    this.id,
    required this.source,
    this.attemptCount = 5,
    this.photoPath,
    this.note,
    DateTime? capturedAt,
    this.acknowledged = false,
  }) : capturedAt = capturedAt ?? DateTime.now();

  bool get isDeviceLock => source == 'device_lock';

  String get sourceLabel =>
      isDeviceLock ? 'Phone Lock Screen' : 'Finzy App Lock';

  SecurityEventModel copyWith({
    int? id,
    String? source,
    int? attemptCount,
    String? photoPath,
    String? note,
    DateTime? capturedAt,
    bool? acknowledged,
  }) {
    return SecurityEventModel(
      id: id ?? this.id,
      source: source ?? this.source,
      attemptCount: attemptCount ?? this.attemptCount,
      photoPath: photoPath ?? this.photoPath,
      note: note ?? this.note,
      capturedAt: capturedAt ?? this.capturedAt,
      acknowledged: acknowledged ?? this.acknowledged,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'source': source,
        'attempt_count': attemptCount,
        'photo_path': photoPath,
        'note': note,
        'captured_at': capturedAt.toIso8601String(),
        'acknowledged': acknowledged ? 1 : 0,
      };

  factory SecurityEventModel.fromMap(Map<String, dynamic> map) =>
      SecurityEventModel(
        id: map['id'] as int?,
        source: map['source'] as String? ?? 'app_lock',
        attemptCount: (map['attempt_count'] as num?)?.toInt() ?? 5,
        photoPath: map['photo_path'] as String?,
        note: map['note'] as String?,
        capturedAt: DateTime.parse(map['captured_at'] as String),
        acknowledged: (map['acknowledged'] as num?)?.toInt() == 1,
      );
}
