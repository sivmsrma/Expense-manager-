class TransactionModel {
  final int? id;
  final double amount;
  final String type; // 'expense' | 'income'
  final int? categoryId;
  final String paymentMode; // 'UPI', 'Cash', 'Card', 'Bank'
  final int? accountId;
  final int? tagId;
  final String? receiptPath;
  final DateTime? warrantyExpiry;
  final String? paymentApp;
  final String? merchantName;
  final String? note;
  final DateTime date;
  final String source; // 'manual' | 'auto_notif' | 'auto_shortcut' | 'template'
  final String status; // 'confirmed' | 'pending_review'
  final String? dedupHash;

  const TransactionModel({
    this.id,
    required this.amount,
    required this.type,
    this.categoryId,
    required this.paymentMode,
    this.accountId,
    this.tagId,
    this.receiptPath,
    this.warrantyExpiry,
    this.paymentApp,
    this.merchantName,
    this.note,
    required this.date,
    this.source = 'manual',
    this.status = 'confirmed',
    this.dedupHash,
  });

  bool get hasReceipt => receiptPath != null && receiptPath!.isNotEmpty;
  bool get hasWarranty => warrantyExpiry != null;

  TransactionModel copyWith({
    int? id,
    double? amount,
    String? type,
    int? categoryId,
    String? paymentMode,
    int? accountId,
    int? tagId,
    String? receiptPath,
    DateTime? warrantyExpiry,
    bool clearTag = false,
    bool clearReceipt = false,
    bool clearWarranty = false,
    String? paymentApp,
    String? merchantName,
    String? note,
    DateTime? date,
    String? source,
    String? status,
    String? dedupHash,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      paymentMode: paymentMode ?? this.paymentMode,
      accountId: accountId ?? this.accountId,
      tagId: clearTag ? null : (tagId ?? this.tagId),
      receiptPath: clearReceipt ? null : (receiptPath ?? this.receiptPath),
      warrantyExpiry:
          clearWarranty ? null : (warrantyExpiry ?? this.warrantyExpiry),
      paymentApp: paymentApp ?? this.paymentApp,
      merchantName: merchantName ?? this.merchantName,
      note: note ?? this.note,
      date: date ?? this.date,
      source: source ?? this.source,
      status: status ?? this.status,
      dedupHash: dedupHash ?? this.dedupHash,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'amount': amount,
        'type': type,
        'category_id': categoryId,
        'payment_mode': paymentMode,
        'account_id': accountId,
        'tag_id': tagId,
        'receipt_path': receiptPath,
        'warranty_expiry': warrantyExpiry?.toIso8601String(),
        'payment_app': paymentApp,
        'merchant_name': merchantName,
        'note': note,
        'date': date.toIso8601String(),
        'source': source,
        'status': status,
        'dedup_hash': dedupHash,
      };

  factory TransactionModel.fromMap(Map<String, dynamic> map) =>
      TransactionModel(
        id: map['id'] as int?,
        amount: (map['amount'] as num).toDouble(),
        type: map['type'] as String,
        categoryId: map['category_id'] as int?,
        paymentMode: map['payment_mode'] as String,
        accountId: map['account_id'] as int?,
        tagId: map['tag_id'] as int?,
        receiptPath: map['receipt_path'] as String?,
        warrantyExpiry: map['warranty_expiry'] != null
            ? DateTime.parse(map['warranty_expiry'] as String)
            : null,
        paymentApp: map['payment_app'] as String?,
        merchantName: map['merchant_name'] as String?,
        note: map['note'] as String?,
        date: DateTime.parse(map['date'] as String),
        source: map['source'] as String? ?? 'manual',
        status: map['status'] as String? ?? 'confirmed',
        dedupHash: map['dedup_hash'] as String?,
      );
}
