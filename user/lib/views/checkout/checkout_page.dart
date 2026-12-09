import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:user_app_flutter/app/app_scope.dart';
import 'package:user_app_flutter/app/navigation.dart';
import 'package:user_app_flutter/views/checkout/address_selection_page.dart';
import 'package:user_app_flutter/views/checkout/payment_page.dart';
import 'package:user_app_flutter/views/checkout/tip_page.dart';

import '../../models/checkout_draft.dart';
import '../../models/json.dart';
import '../../services/api_service.dart';
import '../../services/openpay.dart';
import '../widgets/app_widgets.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});
  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> with PageActions {
  Json cart = {}, user = {}, payment = {};
  List<Json> addresses = [];
  List<String> dates = [], times = [], tips = ['5', '10', '15', '20', '25'];
  String? type, schedule, date, time, addressId, addressName;
  double tip = 0, ecash = 0;
  bool loaded = false;
  OpenpayController? openpay;
  String? token, device;
  @override
  void initState() {
    super.initState();
    cart = normalizeCart(app.storage.json('checkout_data'));
    payment = object(app.storage.json('checkout_payment_draft'));
    if (!['1', '2'].contains(string(payment['payment']))) {
      payment.remove('payment');
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  @override
  void dispose() {
    openpay?.dispose();
    super.dispose();
  }

  CheckoutDraft get draft => CheckoutDraft(
    cart: CartModel.fromJson(cart),
    payment: payment,
    type: type,
    schedule: schedule,
    date: date,
    time: time,
    addressId: addressId,
    tip: tip,
    walletUsed: ecash,
  );
  double get total => draft.total;
  double get payable => draft.payable;
  String get storeId => string(
    rows(cart['data']).firstOrNull?['store_id'],
    app.storage.get('cart_store_id', '0'),
  );
  bool get completeCard => draft.completeCard;
  bool get allSet => draft.isComplete;
  void updateEcash() {
    ecash = truth(payment['hasEcash'])
        ? math.min(number(user['wallet']), total)
        : 0;
  }

  Future<void> refreshCart() async {
    cart = normalizeCart((await app.cart.getCart())['data']);
    await app.syncCart(cart);
    await app.storage.setJson('checkout_data', cart);
    await app.storage.remove('checkout_pending_address_refresh');
    updateEcash();
  }

  Future<void> load() => perform(() async {
    if (!app.storage.authenticated) {
      if (mounted) go(context, '/login', root: true);
      return;
    }
    await refreshCart();
    if (rows(cart['data']).isEmpty) {
      if (mounted) {
        toast(context, 'Carrito vacío');
        back(context, '/cart');
      }
      return;
    }
    final response = await app.account.userInfo(
      store: storeId,
      cart: app.storage.cartNo,
    );
    addresses = rows(response['address']);
    user = object(response['data']);
    dates = values(response['dates']).map((v) => string(v)).toList();
    times = values(response['times']).map((v) => string(v)).toList();
    final source =
        response['tips'] ??
        response['tip_options'] ??
        response['tip'] ??
        object(response['setting'])['tips'];
    final raw = source is List ? source : string(source).split(',');
    final parsed = raw
        .map((v) => number(v))
        .where((v) => v > 0)
        .map((v) => string(v))
        .toSet()
        .toList();
    if (parsed.isNotEmpty) tips = parsed;
    await app.storage.setJson('years', response['year'] ?? []);
    if (response['stock'] == false) {
      if (mounted) {
        toast(context, 'Algunos productos están agotados, revisa tu carrito.');
        back(context, '/cart');
      }
      return;
    }
    final lat = number(app.storage.get('current_lat')),
        lng = number(app.storage.get('current_lng'));
    addressName = app.storage.get('current_add');
    final match = addresses
        .where(
          (a) =>
              (number(a['lat']) - lat).abs() < .0001 &&
              (number(a['lng']) - lng).abs() < .0001,
        )
        .firstOrNull;
    if (match != null) {
      addressId = string(match['id']);
      addressName = string(match['address']);
    }
    updateEcash();
    loaded = true;
    if (truth(app.settings['openpay_enabled']) &&
        present(app.settings['openpay_merchant_id']) &&
        present(app.settings['openpay_public_key']) &&
        openpay == null) {
      openpay = OpenpayController(app.config, app.settings);
      unawaited(openpay!.initialize().catchError((Object _) {}));
    }
  });
  Future<void> selectAddress() async {
    final selected = await Navigator.push<Json>(
      context,
      animatedPageRoute(
        builder: (_) => AddressSelectionPage(addresses: addresses),
      ),
    );
    if (!mounted) return;
    if (selected != null) {
      await perform(() async {
        addressId = string(selected['id']);
        addressName = string(selected['address']);
        await app.saveLocation(
          number(selected['lat']),
          number(selected['lng']),
          addressName!,
          postal: '',
        );
        await refreshCart();
        if (mounted) {
          toast(
            context,
            'Dirección de entrega cambiada, los cargos pueden variar.',
          );
        }
      });
    } else if (app.storage.has('checkout_pending_address_refresh')) {
      await load();
    }
  }

  Future<void> selectPayment() async {
    final selected = await Navigator.push<Json>(
      context,
      animatedPageRoute(
        builder: (_) => PaymentPage(
          total: total,
          wallet: number(user['wallet']),
          initial: payment,
        ),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      payment = selected;
      updateEcash();
    });
    // Card data stays in memory, including while adding an address.
    await app.storage.setJson('checkout_payment_draft', {
      'payment': payment['payment'],
      'hasEcash': payment['hasEcash'],
    });
  }

  Future<void> selectTip() async {
    final value = await Navigator.push<double>(
      context,
      animatedPageRoute(
        builder: (_) => TipPage(tips: tips, selected: tip),
      ),
    );
    if (value != null && mounted) {
      setState(() {
        tip = value;
        updateEcash();
      });
    }
  }

  Future<void> submit() => perform(() async {
    if (!allSet) return;
    await refreshCart();
    if (rows(cart['data']).isEmpty) throw const ApiException('Carrito vacío');
    if (mixedStores(cart)) {
      throw const ApiException(
        'Solo puedes ordenar productos de una tienda por pedido.',
      );
    }
    if (cart['open'] == false) {
      throw const ApiException('La tienda está cerrada.');
    }
    if (!allSet) throw const ApiException('Completa los datos del pedido.');
    final lat = app.storage.get('current_lat'),
        lng = app.storage.get('current_lng');
    if (type == '1') {
      if (!app.storage.hasLocation || !present(addressId)) {
        throw const ApiException('Selecciona una dirección de entrega válida.');
      }
      final range = await app.checkout.checkDeliveryRange(lat, lng);
      if (!truth(range['status']) ||
          (number(range['max_km']) > 0 &&
              number(range['distance']) > number(range['max_km']))) {
        throw const ApiException(
          'Aún no tenemos servicio en esa ubicación. Pronto estaremos contigo.',
        );
      }
    }
    final payByCard = draft.payable > 0 && string(payment['payment']) == '2';
    if (payByCard) {
      if (openpay == null) {
        throw const ApiException('Openpay no está disponible en este momento.');
      }
      final card = {
        'holder_name': payment['card_holder'],
        'card_number': string(payment['card_no']).replaceAll(RegExp(r'\D'), ''),
        'expiration_month': string(payment['exp_month']).padLeft(2, '0'),
        'expiration_year': string(payment['exp_year'])
            .substring(string(payment['exp_year']).length - 2),
        'cvv2': payment['cvv'],
      };
      final result = await openpay!.tokenize(card);
      token = string(result['token']);
      device = string(result['device']);
      if (!present(token) || !present(device)) {
        throw const ApiException('No se pudo validar la tarjeta con Openpay.');
      }
    }
    final response = await app.checkout.order({
      'payment': payment['payment'],
      'cart_no': app.storage.cartNo,
      'payment_id': null,
      'otype': type,
      'odate': schedule,
      'order_date': date,
      'order_time': time,
      'user_id': app.storage.get('user_id'),
      'address': addressId,
      'city_id': 0,
      'lat': lat,
      'lng': lng,
      'ecash': ecash,
      'comment': app.storage.get('cooking_notes'),
      'tip': tip,
      if (payByCard) ...{
        'openpay_token_id': token,
        'openpay_device_session_id': device,
      },
    });
    if (truth(response['error'])) {
      throw ApiException(
        string(response['msg'], 'No se pudo completar el pedido.'),
      );
    }
    final payload = object(response['data']),
        order = object(object(response['data'])['data']);
    final id = order['id'] ?? order['order_id'];
    if (!present(id)) {
      throw const ApiException(
        'El servidor no devolvió el identificador del pedido.',
      );
    }
    await app.storage.setJson('order_data', payload);
    await app.cacheOrders([
      {...order, 'store_id': order['store_id'] ?? storeId},
    ]);
    final redirect = string(payment['payment']) == '2'
        ? bankVerificationUri(
            response['openpay_redirect_url'],
            response['openpay_charge_status'],
          )
        : null;
    var share = false;
    if (redirect == null &&
        string(object(cart['store'])['whatsapp_new_order']) == '0' &&
        mounted) {
      share = await confirm(
        context,
        '¡Gracias! Tu pedido se registró correctamente.',
        '¿Quieres enviar una copia de este pedido por WhatsApp?',
        action: 'Sí, enviar',
        cancel: 'No',
      );
    }
    final shareUri = share ? whatsappMessage() : null;
    await app.clearCart();
    if (!mounted) return;
    go(context, '/detail/$id', root: true);
    if (redirect != null) await openLink(context, redirect);
    if (shareUri != null && mounted) await openLink(context, shareUri);
  });
  Uri whatsappMessage() {
    final store = object(cart['store']);
    final text = StringBuffer(
      'Hola *${store['name']}*, te comparto los detalles de mi pedido. Cualquier duda pueden escribirme por WhatsApp.\n\n',
    );
    for (final item in rows(cart['data'])) {
      text.writeln(
        '${item['item']} - ${item['qty']} ${item['qtyName'] ?? ''} - ${app.currency}${number(item['price']) * number(item['qty'])}\n',
      );
      for (final addon in rows(item['addon'])) {
        text.writeln(
          '----${addon['name']} ×${number(addon['qty']).toInt()} - ${app.currency}${amount(addon['charged_price'] ?? addon['price'])}\n',
        );
      }
    }
    text.write(
      '*Tipo de pedido* : ${type == '1' ? 'Entrega a domicilio' : 'Recoger en tienda'}\n\n*Fecha y hora de entrega* : ${schedule == '1' ? 'Entrega para hoy' : '$date $time'}\n\n*Datos del usuario*\n*Nombre* : ${user['name']}\n*Teléfono* : ${user['phone']}',
    );
    if (type == '1') text.write('\n*dirección* : $addressName');
    text.write('\n\n*Valor total* : ${app.currency}$total');
    if (type == '1' && number(cart['d_charges']) > 0) {
      text.write(
        '\n\n*Costo de entrega* : ${app.currency}${cart['d_charges']}',
      );
    }
    text.write(
      '\n\n*Forma de pago* : ${string(payment['payment']) == '1' ? 'Pago contra entrega' : 'Pago online'}',
    );
    return app.config.whatsapp(store['whatsapp'], text.toString());
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    return AppPage(
      title: 'Finalizar Pedido',
      nav: false,
      child: !loaded
          ? busy
                ? const Center(child: CircularProgressIndicator())
                : LoadError(error ?? 'No se pudo cargar el pedido.', load)
          : Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Heading(
                      'Tu Pedido',
                      subtitle: 'Confirma los detalles para finalizar tu orden',
                    ),
                    Section(
                      child: Column(
                        children: [
                          dropdown(
                            'Tipo de entrega',
                            type,
                            const ['1', '2'],
                            const ['Entrega a domicilio', 'Recoger en tienda'],
                            (v) {
                              type = v;
                              updateEcash();
                            },
                          ),
                          dropdown(
                            'Programación',
                            schedule,
                            const ['1', '2'],
                            const ['Hoy mismo', 'Programar para después'],
                            (v) => schedule = v,
                          ),
                          if (schedule == '2') ...[
                            dropdown(
                              'Fecha de entrega',
                              date,
                              dates,
                              dates,
                              (v) => date = v,
                            ),
                            dropdown(
                              'Hora de entrega',
                              time,
                              times,
                              times,
                              (v) => time = v,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (type == '1')
                      Section(
                        onTap: selectTip,
                        child: InfoRow(
                          'Apoya a tu repartidor',
                          '¿Deseas agregar una propina extra?',
                          icon: Icons.auto_awesome_outlined,
                          trailing: tip > 0
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('${app.currency}${amount(tip)}'),
                                    IconButton(
                                      onPressed: () => setState(() {
                                        tip = 0;
                                        updateEcash();
                                      }),
                                      icon: const Icon(Icons.close),
                                    ),
                                  ],
                                )
                              : const Icon(Icons.chevron_right),
                        ),
                      ),
                    const Heading('Dirección y Pago'),
                    Section(
                      child: Column(
                        children: [
                          if (type == '1')
                            InfoRow(
                              'Dirección de entrega',
                              string(addressName, 'Seleccionar ubicación...'),
                              icon: Icons.location_on_outlined,
                              onTap: selectAddress,
                            ),
                          InfoRow(
                            'Método de Pago',
                            paymentLabels[string(payment['payment'])] ??
                                (truth(payment['hasEcash'])
                                    ? 'Saldo de billetera'
                                    : 'Seleccionar método...'),
                            icon: Icons.account_balance_wallet_outlined,
                            onTap: selectPayment,
                          ),
                          TotalRow(
                            'Total a pagar',
                            '${app.currency}${amount(total)}',
                            total: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    ActionButton(
                      'Ordenar ahora',
                      icon: Icons.shopping_cart_outlined,
                      busy: busy,
                      onPressed: allSet ? submit : null,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Text(
                        'Al ordenar, aceptas nuestros términos y condiciones.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: muted),
                      ),
                    ),
                    if (error != null)
                      Text(
                        error!,
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                      ),
                  ],
                ),
                if (openpay != null)
                  Positioned(bottom: 0, right: 0, child: openpay!.view),
              ],
            ),
    );
  }

  Widget dropdown(
    String label,
    String? selected,
    List<String> options,
    List<String> labels,
    ValueChanged<String?> change,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: selected,
      decoration: InputDecoration(labelText: label),
      items: List.generate(
        options.length,
        (i) => DropdownMenuItem(
          value: options[i],
          child: Text(
            labels[i],
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
        ),
      ),
      onChanged: busy ? null : (value) => setState(() => change(value)),
    ),
  );
}
