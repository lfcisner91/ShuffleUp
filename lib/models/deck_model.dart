import 'package:cloud_firestore/cloud_firestore.dart';

/// Deck model for card decks (poker or prompts)
class DeckModel {
  final String id;
  final String name;
  final String description;
  final DeckType type;
  final List<String> cards;
  final DateTime createdAt;
  final DateTime updatedAt;

  DeckModel({
    required this.id,
    required this.name,
    this.description = '',
    required this.type,
    required this.cards,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DeckModel.fromJson(Map<String, dynamic> json) => DeckModel(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String? ?? '',
    type: DeckType.fromString(json['type'] as String),
    cards: (json['cards'] as List<dynamic>).cast<String>(),
    createdAt: (json['createdAt'] as Timestamp).toDate(),
    updatedAt: (json['updatedAt'] as Timestamp).toDate(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'type': type.value,
    'cards': cards,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
  };

  DeckModel copyWith({
    String? id,
    String? name,
    String? description,
    DeckType? type,
    List<String>? cards,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => DeckModel(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    type: type ?? this.type,
    cards: cards ?? this.cards,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

/// Deck type enum
enum DeckType {
  poker('poker'),
  prompts('prompts');

  final String value;
  const DeckType(this.value);

  static DeckType fromString(String value) {
    return DeckType.values.firstWhere((e) => e.value == value);
  }
}
