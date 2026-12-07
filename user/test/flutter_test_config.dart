import 'dart:async';

import 'package:package_info_plus/package_info_plus.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  FlutterSecureStorage.setMockInitialValues({});
  PackageInfo.setMockInitialValues(
    appName: 'Dtodo',
    packageName: 'com.fdaUserNewApp.App',
    version: '1.0.4',
    buildNumber: '5',
    buildSignature: '',
  );
  await testMain();
}
