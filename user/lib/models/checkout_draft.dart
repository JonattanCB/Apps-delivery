import 'dart:math' as math;

import 'cart_model.dart';
import 'json_value.dart';

class CheckoutDraft {
  const CheckoutDraft({
    required this.cart,
    required this.payment,
    this.type,
    this.schedule,
    this.date,
    this.time,
    this.addressId,
    this.tip = 0,
    this.walletUsed = 0,
  });
  final CartModel cart;
  final Json payment;
  final String? type, schedule, date, time, addressId;
  final double tip, walletUsed;
  double get total =>
      money(math.max(cart.total - (type == '2' ? cart.delivery : 0), 0) + tip);
  double get payable => money(math.max(total - walletUsed, 0));
  bool get completeCard => [
    'card_holder',
    'card_no',
    'exp_month',
    'exp_year',
    'cvv',
  ].every((key) => present(payment[key]));
  bool get isComplete =>
      type != null &&
      schedule != null &&
      (payable <= 0 || present(payment['payment'])) &&
      (payable <= 0 || string(payment['payment']) != '2' || completeCard) &&
      (type != '1' || present(addressId)) &&
      (schedule != '2' || (present(date) && present(time)));
}
