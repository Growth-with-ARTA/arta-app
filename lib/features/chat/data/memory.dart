/// Something about the user that they let Tanya ARTA remember.
class Memory {
  Memory.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      content = json['content'] as String,
      updatedAt = DateTime.parse(json['updated_at'] as String).toLocal();

  /// The most the server takes.
  static const longest = 200;

  final String id;
  final String content;
  final DateTime updatedAt;
}

/// What an answer would like to remember. It is nothing until the user saves it.
class MemoryProposal {
  MemoryProposal.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      content = json['content'] as String,
      livingCost = json['kind'] == 'living_cost' ? json['amount'] as int : null;

  final String id;
  final String content;

  /// What a month costs, which belongs in the profile; null for anything else.
  final int? livingCost;
}
