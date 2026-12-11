import 'package:material_ui/material_ui.dart';

class TagModel {
  final int? id;
  final String name;
  final int colorHex;
  final bool isArchived;

  const TagModel({
    this.id,
    required this.name,
    required this.colorHex,
    this.isArchived = false,
  });

  Color get color => Color(colorHex);

  TagModel copyWith({
    int? id,
    String? name,
    int? colorHex,
    bool? isArchived,
  }) {
    return TagModel(
      id: id ?? this.id,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      isArchived: isArchived ?? this.isArchived,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'color_hex': colorHex,
        'is_archived': isArchived ? 1 : 0,
      };

  factory TagModel.fromMap(Map<String, dynamic> map) => TagModel(
        id: map['id'] as int?,
        name: map['name'] as String,
        colorHex: (map['color_hex'] as num).toInt(),
        isArchived: (map['is_archived'] as int? ?? 0) == 1,
      );
}
