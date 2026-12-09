import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../config/app_config.dart';
import '../models/json.dart';
import 'api_service.dart';

/// Only the payment provider SDK runs in a platform view; forms stay in Flutter.
class OpenpayController {
  OpenpayController(this.config, this.settings);
  final AppConfig config;
  final Json settings;
  WebViewController? _controller;
  final _ready = Completer<void>();
  Completer<Json>? _token;
  String? deviceId;
  bool disposed = false;
  Future<void> initialize() async {
    // Attach an error listener before remote scripts can send their result.
    unawaited(_ready.future.catchError((Object _) {}));
    final controller = WebViewController();
    _controller = controller;
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.addJavaScriptChannel(
      'PaymentBridge',
      onMessageReceived: (message) {
        if (disposed) return;
        final data = object(jsonDecode(message.message));
        if (data['event'] == 'ready') {
          deviceId = string(data['device']);
          if (!_ready.isCompleted) _ready.complete();
        } else if (data['event'] == 'token') {
          if (_token != null && !_token!.isCompleted) {
            _token!.complete({'token': data['id'], 'device': deviceId});
          }
        } else if (data['event'] == 'error') {
          final error = ApiException(
            string(
              data['message'],
              'Openpay no está disponible en este momento.',
            ),
          );
          if (!_ready.isCompleted) _ready.completeError(error);
          if (_token != null && !_token!.isCompleted) {
            _token!.completeError(error);
          }
        }
      },
    );
    final merchant = jsonEncode(string(settings['openpay_merchant_id']));
    final key = jsonEncode(string(settings['openpay_public_key']));
    await controller.loadHtmlString(
      '''<!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1"></head><body>
<form id="payment-form"><div id="device-session"></div></form>
<script src="${config.get('OPENPAY_JS_URL')}"></script>
<script src="${config.get('OPENPAY_DATA_JS_URL')}"></script>
<script>
function send(data){PaymentBridge.postMessage(JSON.stringify(data));}
try {
  OpenPay.hostname = 'https://api.openpay.pe/v1/';
  OpenPay.sandboxHostname = 'https://sandbox-api.openpay.pe/v1/';
  OpenPay.deviceData._hostname = 'https://api.openpay.pe/';
  OpenPay.deviceData._sandboxHostname = 'https://sandbox-api.openpay.pe/';
  OpenPay.setId($merchant); OpenPay.setApiKey($key); OpenPay.setSandboxMode(${truth(settings['openpay_sandbox'])});
  const device = OpenPay.deviceData.setup('payment-form','device-session');
  send({event:'ready',device:device});
} catch(e) { send({event:'error',message:'Openpay no está disponible en este momento.'}); }
window.tokenize = function(card) {
  if (!OpenPay.card.validateCardNumber(card.card_number)) { send({event:'error',message:'El número de tarjeta no es válido.'}); return; }
  if (!OpenPay.card.validateExpiry(card.expiration_month,card.expiration_year)) { send({event:'error',message:'La fecha de expiración no es válida.'}); return; }
  if (!OpenPay.card.validateCVC(card.cvv2)) { send({event:'error',message:'El CVV no es válido.'}); return; }
  OpenPay.token.create(card, function(r){send({event:'token',id:r.data.id});}, function(e){send({event:'error',message:e.data && e.data.description || 'No se pudo validar la tarjeta con Openpay.'});});
};
</script></body></html>''',
      baseUrl: config.siteUrl,
    );
    await _ready.future.timeout(const Duration(seconds: 20));
  }

  Widget get view => _controller == null
      ? const SizedBox.shrink()
      : SizedBox(
          width: 1,
          height: 1,
          child: IgnorePointer(child: WebViewWidget(controller: _controller!)),
        );
  Future<Json> tokenize(Json card) async {
    if (!present(settings['openpay_merchant_id']) ||
        !present(settings['openpay_public_key'])) {
      throw const ApiException('Openpay no está disponible en este momento.');
    }
    await _ready.future.timeout(
      const Duration(seconds: 20),
      onTimeout: () => throw const ApiException(
        'No se pudo cargar Openpay. Intenta nuevamente.',
      ),
    );
    _token = Completer<Json>();
    await _controller!.runJavaScript('window.tokenize(${jsonEncode(card)});');
    return _token!.future.timeout(
      const Duration(seconds: 25),
      onTimeout: () => throw const ApiException(
        'No se pudo validar la tarjeta con Openpay.',
      ),
    );
  }

  void dispose() {
    disposed = true;
  }
}
