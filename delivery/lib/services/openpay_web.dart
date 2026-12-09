import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import '../config/app_config.dart';
import '../models/json.dart';
import 'api_service.dart';

class OpenpayController {
  OpenpayController(this.config, this.settings);
  final AppConfig config;
  final Json settings;
  Future<void>? _ready;
  String? deviceId;
  web.HTMLFormElement? _form;
  Future<void> initialize() => _ready ??= _initialize();
  Future<void> _script(String url) async {
    final script = web.HTMLScriptElement()..src = url;
    final result = Completer<void>();
    script.onload = ((web.Event _) {
      result.complete();
    }).toJS;
    script.onerror = ((web.Event _) {
      result.completeError(const ApiException('No se pudo cargar Openpay.'));
    }).toJS;
    web.document.head!.append(script);
    await result.future.timeout(const Duration(seconds: 20));
  }

  JSObject get sdk => web.window.getProperty<JSObject>('OpenPay'.toJS);
  Future<void> _initialize() async {
    await _script(config.get('OPENPAY_JS_URL'));
    await _script(config.get('OPENPAY_DATA_JS_URL'));
    sdk.setProperty('hostname'.toJS, 'https://api.openpay.pe/v1/'.toJS);
    sdk.setProperty(
      'sandboxHostname'.toJS,
      'https://sandbox-api.openpay.pe/v1/'.toJS,
    );
    final deviceData = sdk.getProperty<JSObject>('deviceData'.toJS);
    deviceData.setProperty('_hostname'.toJS, 'https://api.openpay.pe/'.toJS);
    deviceData.setProperty(
      '_sandboxHostname'.toJS,
      'https://sandbox-api.openpay.pe/'.toJS,
    );
    sdk.callMethod<JSAny?>(
      'setId'.toJS,
      string(settings['openpay_merchant_id']).toJS,
    );
    sdk.callMethod<JSAny?>(
      'setApiKey'.toJS,
      string(settings['openpay_public_key']).toJS,
    );
    sdk.callMethod<JSAny?>(
      'setSandboxMode'.toJS,
      truth(settings['openpay_sandbox']).toJS,
    );
    _form = web.HTMLFormElement()
      ..id = 'payment-form'
      ..style.display = 'none';
    web.document.body!.append(_form!);
    final result = sdk
        .getProperty<JSObject>('deviceData'.toJS)
        .callMethod<JSAny?>('setup'.toJS, 'payment-form'.toJS);
    deviceId = (result.dartify() ?? '').toString();
  }

  Widget get view => const SizedBox.shrink();
  Future<Json> tokenize(Json card) async {
    await initialize();
    final result = Completer<Json>();
    sdk
        .getProperty<JSObject>('token'.toJS)
        .callMethod<JSAny?>(
          'create'.toJS,
          card.jsify(),
          ((JSAny response) {
            final data = object(response.dartify());
            result.complete({
              'token': object(data['data'])['id'],
              'device': deviceId,
            });
          }).toJS,
          ((JSAny error) {
            final data = object(error.dartify());
            result.completeError(
              ApiException(
                string(
                  object(data['data'])['description'],
                  'No se pudo validar la tarjeta con Openpay.',
                ),
              ),
            );
          }).toJS,
        );
    return result.future.timeout(const Duration(seconds: 25));
  }

  void dispose() {
    _form?.remove();
  }
}
