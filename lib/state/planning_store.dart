import 'package:material_ui/material_ui.dart';

import '../core/db/daos/goal_dao.dart';
import '../core/db/daos/subscription_dao.dart';
import '../core/db/daos/udhar_dao.dart';
import '../core/db/daos/voucher_dao.dart';
import '../core/services/notification_service.dart';
import '../models/goal_model.dart';
import '../models/subscription_model.dart';
import '../models/udhar_model.dart';
import '../models/voucher_model.dart';

class PlanningStore extends ChangeNotifier {
  final UdharDao _udharDao = UdharDao();
  final SubscriptionDao _subscriptionDao = SubscriptionDao();
  final GoalDao _goalDao = GoalDao();
  final VoucherDao _voucherDao = VoucherDao();

  List<UdharModel> _udharEntries = [];
  List<SubscriptionModel> _subscriptions = [];
  List<GoalModel> _goals = [];
  List<VoucherModel> _vouchers = [];

  List<UdharModel> get udharEntries => List.unmodifiable(_udharEntries);
  List<SubscriptionModel> get subscriptions => List.unmodifiable(_subscriptions);
  List<GoalModel> get goals => List.unmodifiable(_goals);
  List<VoucherModel> get vouchers => List.unmodifiable(_vouchers);

  double get pendingUdharToReceive {
    double sum = 0;
    for (final u in udharEntries) {
      if (u.isPending && u.isGiven) sum += u.amount;
    }
    return sum;
  }

  double get pendingUdharToPay {
    double sum = 0;
    for (final u in udharEntries) {
      if (u.isPending && !u.isGiven) sum += u.amount;
    }
    return sum;
  }

  double get pendingUdharBalanceImpact {
    double impact = 0;
    for (final u in udharEntries) {
      if (!u.isPending || !u.affectBalance) continue;
      impact += u.isGiven ? -u.amount : u.amount;
    }
    return impact;
  }

  double get monthlySubscriptionSpend {
    double sum = 0;
    for (final sub in subscriptions) {
      if (sub.isActive) sum += sub.monthlyEquivalent;
    }
    return sum;
  }

  List<SubscriptionModel> get expiringSoonSubscriptions =>
      subscriptions.where((s) => s.isExpiringSoon()).toList();

  List<VoucherModel> get activeVouchers =>
      vouchers.where((v) => !v.isRedeemed && !v.isExpired()).toList();

  List<VoucherModel> get expiringSoonVouchers =>
      vouchers.where((v) => v.isExpiringSoon(withinDays: 3)).toList();

  double get activeVoucherTotalValue =>
      activeVouchers.fold<double>(0, (sum, v) => sum + (v.valueAmount ?? 0));

  Future<void> load() async {
    final results = await Future.wait([
      _udharDao.getAll(),
      _subscriptionDao.getAll(),
      _goalDao.getAll(),
      _voucherDao.getAll(),
    ]);
    _udharEntries = results[0] as List<UdharModel>;
    _subscriptions = results[1] as List<SubscriptionModel>;
    _goals = results[2] as List<GoalModel>;
    _vouchers = results[3] as List<VoucherModel>;
    notifyListeners();
  }

  Future<void> addUdhar(UdharModel entry) async {
    await _udharDao.insert(entry);
    _udharEntries = await _udharDao.getAll();
    notifyListeners();
  }

  Future<void> updateUdhar(UdharModel entry) async {
    await _udharDao.update(entry);
    _udharEntries = await _udharDao.getAll();
    notifyListeners();
  }

  Future<void> toggleSettleUdhar(UdharModel entry) async {
    final nowSettling = entry.isPending;
    final updated = entry.copyWith(
      status: nowSettling ? 'settled' : 'pending',
      settledAt: nowSettling ? DateTime.now() : null,
      clearSettledAt: !nowSettling,
    );
    await _udharDao.update(updated);
    _udharEntries = await _udharDao.getAll();
    notifyListeners();
  }

  Future<void> deleteUdhar(int id) async {
    await _udharDao.delete(id);
    _udharEntries = await _udharDao.getAll();
    notifyListeners();
  }

  Future<void> addSubscription(SubscriptionModel sub) async {
    if (sub.remindDaysBefore >= 0 && sub.isActive) {
      await NotificationService.instance.requestPermissions();
    }
    final insertedId = await _subscriptionDao.insert(sub);
    _subscriptions = await _subscriptionDao.getAll();
    await NotificationService.instance.syncSubscriptionReminders(
      sub.copyWith(id: insertedId),
    );
    notifyListeners();
  }

  Future<void> updateSubscription(SubscriptionModel sub) async {
    if (sub.remindDaysBefore >= 0 && sub.isActive) {
      await NotificationService.instance.requestPermissions();
    }
    await _subscriptionDao.update(sub);
    _subscriptions = await _subscriptionDao.getAll();
    await NotificationService.instance.syncSubscriptionReminders(sub);
    notifyListeners();
  }

  Future<SubscriptionModel> markSubscriptionRenewed(SubscriptionModel sub) async {
    final updated = sub.copyWith(
      expiryDate: sub.computeNextExpiryDate(),
      status: 'active',
    );
    await _subscriptionDao.update(updated);
    await NotificationService.instance.syncSubscriptionReminders(updated);
    _subscriptions = await _subscriptionDao.getAll();
    notifyListeners();
    return updated;
  }

  Future<void> deleteSubscription(int id) async {
    await _subscriptionDao.delete(id);
    await NotificationService.instance.cancelSubscriptionReminders(id);
    _subscriptions = await _subscriptionDao.getAll();
    notifyListeners();
  }

  Future<void> addGoal(GoalModel goal) async {
    await _goalDao.insert(goal);
    _goals = await _goalDao.getAll();
    notifyListeners();
  }

  Future<void> updateGoal(GoalModel goal) async {
    await _goalDao.update(goal);
    _goals = await _goalDao.getAll();
    notifyListeners();
  }

  Future<void> contributeToGoal(GoalModel goal, double amount) async {
    final newSaved = goal.savedAmount + amount;
    final completed = newSaved >= goal.targetAmount;
    final updated = goal.copyWith(
      savedAmount: newSaved,
      status: completed ? 'completed' : 'active',
    );
    await _goalDao.update(updated);
    _goals = await _goalDao.getAll();
    notifyListeners();
  }

  Future<void> deleteGoal(int id) async {
    await _goalDao.delete(id);
    _goals = await _goalDao.getAll();
    notifyListeners();
  }

  Future<void> addVoucher(VoucherModel voucher) async {
    if (voucher.isActive && voucher.remindDaysBefore >= 0) {
      await NotificationService.instance.requestPermissions();
    }
    await _voucherDao.insert(voucher);
    _vouchers = await _voucherDao.getAll();
    await NotificationService.instance.syncVoucherReminders(_vouchers);
    notifyListeners();
  }

  Future<void> updateVoucher(VoucherModel voucher) async {
    if (voucher.isActive && voucher.remindDaysBefore >= 0) {
      await NotificationService.instance.requestPermissions();
    }
    await _voucherDao.update(voucher);
    _vouchers = await _voucherDao.getAll();
    await NotificationService.instance.syncVoucherReminders(_vouchers);
    notifyListeners();
  }

  Future<void> toggleRedeemVoucher(VoucherModel voucher) async {
    final nextStatus = voucher.isRedeemed ? 'active' : 'redeemed';
    await _voucherDao.update(voucher.copyWith(status: nextStatus));
    _vouchers = await _voucherDao.getAll();
    await NotificationService.instance.syncVoucherReminders(_vouchers);
    notifyListeners();
  }

  Future<void> deleteVoucher(int id) async {
    await _voucherDao.delete(id);
    _vouchers = await _voucherDao.getAll();
    await NotificationService.instance.syncVoucherReminders(_vouchers);
    notifyListeners();
  }
}
