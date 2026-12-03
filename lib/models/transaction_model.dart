class TransactionModel {
  final int? id;
  final double amount;
  final String type; // 'expense' | 'income'
  final int? categoryId;
  final String paymentMode; // 'UPI', 'Cash', 'Card', 'Bank'
  final String? paymentApp; // Future: 'GPay', 'PhonePe', 'Paytm', 'Apple Pay'
  final String? merchantName; // Future: 'Zomato', 'Uber'
  final String? note;
  final DateTime date;
  final String source; // 'manual' | 'auto_notif' | 'auto_shortcut'
  final String status; // 'confirmed' | 'pending_review'
  final String? dedupHash;

  TransactionModel({
    this.id,
    required this.amount,
    required this.type,
    this.categoryId,
    required this.paymentMode,
    this.paymentApp,
    this.merchantName,
    this.note,
    required this.date,
    this.source = 'manual',
    this.status = 'confirmed',
    this.dedupHash,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'amount': amount,
        'type': type,
        'category_id': categoryId,
        'payment_mode': paymentMode,
        'payment_app': paymentApp,
        'merchant_name': merchantName,
        'note': note,
        'date': date.toIso8601String(),
        'source': source,
        'status': status,
        'dedup_hash': dedupHash,
      };

  factory TransactionModel.fromMap(Map<String, dynamic> map) => TransactionModel(
        id: map['id'] as int?,
        amount: (map['amount'] as num).toDouble(),
        type: map['type'] as String,
        categoryId: map['category_id'] as int?,
        paymentMode: map['payment_mode'] as String,
        paymentApp: map['payment_app'] as String?,
        merchantName: map['merchant_name'] as String?,
        note: map['note'] as String?,
        date: DateTime.parse(map['date'] as String),
        source: map['source'] as String? ?? 'manual',
        status: map['status'] as String? ?? 'confirmed',
        dedupHash: map['dedup_hash'] as String?,
      );
}