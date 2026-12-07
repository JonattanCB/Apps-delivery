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
  Future<void> create(
    double value,
    String method, {
    Json token = const {},
  }) async {
    if (value < 10 || value > number(data?['max_recharge'])) {
      throw const ApiException(
        'El monto debe ser al menos 10 y no superar el máximo de recarga.',
      );
    }
    final response = await app.api.createCredit({
      'amount': value,
      'method': method,
      if (method == 'card') ...{
        'token_id': token['token'],
        'device_session_id': token['device'],
      },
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
