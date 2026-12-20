/// A single day's notebook page in the Scratch Book.
class ScratchNote {
  const ScratchNote({
    required this.dateKey,
    required this.content,
    required this.updatedAt,
  });

  /// Format: YYYY-MM-DD
  final String dateKey;
  final String content;
  final DateTime updatedAt;

  DateTime get date {
    final parts = dateKey.split('-');
    if (parts.length != 3) return DateTime.now();
    return DateTime(
      int.tryParse(parts[0]) ?? DateTime.now().year,
      int.tryParse(parts[1]) ?? DateTime.now().month,
      int.tryParse(parts[2]) ?? DateTime.now().day,
    );
  }

  static String keyForDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  Map<String, Object?> toMap() => {
        'date_key': dateKey,
        'content': content,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory ScratchNote.fromMap(Map<String, Object?> map) {
    return ScratchNote(
      dateKey: map['date_key']! as String,
      content: (map['content'] as String?) ?? '',
      updatedAt:
          DateTime.fromMillisecondsSinceEpoch(map['updated_at']! as int),
    );
  }
}
