class UdharModel {
  final int? id;
  final String personName;
  final double amount;
  final String type; // 'given' | 'taken'
  final String? note;
  final DateTime date;
  final DateTime? dueDate;
  final String status; // 'pending' | 'settled'
  final DateTime? settledAt;
  final bool affectBalance;

  const UdharModel({
    this.id,
    required this.personName,
    required this.amount,
    required this.type,
    this.note,
    required this.date,
    this.dueDate,
    this.status = 'pending',
    this.settledAt,
    this.affectBalance = true,
  });

  bool get isGiven => type == 'given';
  bool get isPending => status == 'pending';
  bool get isSettled => status == 'settled';

  UdharModel copyWith({
    int? id,
    String? personName,
    double? amount,
    String? type,
    String? note,
    DateTime? date,
    DateTime? dueDate,
    String? status,
    DateTime? settledAt,
    bool? affectBalance,
    bool clearDueDate = false,
    bool clearSettledAt = false,
  }) {
    return UdharModel(
      id: id ?? this.id,
      personName: personName ?? this.personName,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      note: note ?? this.note,
      date: date ?? this.date,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      status: status ?? this.status,
      settledAt: clearSettledAt ? null : (settledAt ?? this.settledAt),
      affectBalance: affectBalance ?? this.affectBalance,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'person_name': personName,
        'amount': amount,
        'type': type,
        'note': note,
        'date': date.toIso8601String(),
        'due_date': dueDate?.toIso8601String(),
        'status': status,
        'settled_at': settledAt?.toIso8601String(),
        'affect_balance': affectBalance ? 1 : 0,
      };

  factory UdharModel.fromMap(Map<String, dynamic> map) => UdharModel(
        id: map['id'] as int?,
        personName: map['person_name'] as String,
        amount: (map['amount'] as num).toDouble(),
        type: map['type'] as String,
        note: map['note'] as String?,
        date: DateTime.parse(map['date'] as String),
        dueDate: map['due_date'] != null
            ? DateTime.parse(map['due_date'] as String)
            : null,
        status: map['status'] as String? ?? 'pending',
        settledAt: map['settled_at'] != null
            ? DateTime.parse(map['settled_at'] as String)
            : null,
        affectBalance: (map['affect_balance'] as int? ?? 1) == 1,
      );
}
