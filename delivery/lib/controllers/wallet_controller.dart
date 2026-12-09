import '../models/json.dart';
import '../services/api_service.dart';
import 'app_controller.dart';
import 'base_controller.dart';

class WalletController extends BaseController {
  WalletController(this.app);
  final AppController app;
  Json? data;
  Json? payment;
  Future<bool> load() => run(() async {
    final responses = await Future.wait([app.api.earn(), app.api.my()]);
    data = {
      ...object(responses[0]['data']),
      ...object(responses[1]['summary']),
    };
    // earn contains balances, gateway settings and movements. Never replace it
    // with a client-side estimate derived from a filtered order list.
    await app.session.setJson('summary', data);
    await app.cache({'summary': data});
  });
  bool get cardRechargeAvailable {
    final config = object(data?['openpay']);
    return (!config.containsKey('enabled') || truth(config['enabled'])) &&
        string(config['country_code'], 'PE').toUpperCase() == 'PE' &&
        present(config['merchant_id']) &&
        present(config['public_key']);
  }

  void validateAmount(double value) {
    if (!value.isFinite ||
        value < 10 ||
        value > number(data?['max_recharge'])) {
      throw const ApiException(
        'El monto debe ser al menos 10 y no superar el máximo de recarga.',
      );
    }
  }

  Future<void> create(
    double value,
    String method, {
    Json token = const {},
  }) async {
    validateAmount(value);
    if (method != 'card' || !cardRechargeAvailable) {
      throw const ApiException('La recarga con tarjeta no está disponible.');
    }
    if (!present(token['token']) || !present(token['device'])) {
      throw const ApiException('Vuelve a validar la tarjeta antes de pagar.');
    }
    final response = await app.api.createCredit({
      'amount': value,
      'method': method,
      'token_id': token['token'],
      'device_session_id': token['device'],
    });
    payment = object(response['data']);
    await app.cache(response);
    data = {...?data, ...app.summary};
    if (!disposed) notifyListeners();
  }

  Future<void> verify(Json selected) async {
    if (!present(selected['charge_id'])) {
      throw const ApiException('La recarga no tiene una referencia válida.');
    }
    final response = await app.api.verifyCredit(string(selected['charge_id']));
    payment = object(response['data']);
    await app.cache(response);
    data = {...?data, ...app.summary};
    if (!disposed) notifyListeners();
  }

  Future<void> report(String order, List<int> bytes, String filename) async {
    await app.cache(
      await app.api.upload(
        'register-credit-payment',
        {'order_id': order, 'dboy_id': app.session.id},
        'voucher',
        bytes,
        filename,
      ),
    );
  }
}
