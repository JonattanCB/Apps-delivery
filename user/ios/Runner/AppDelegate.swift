import Flutter
import UIKit
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "JalateConfiguration") {
      let channel = FlutterMethodChannel(name: "jalate/config", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { call, result in
        if call.method == "configureMaps", let args = call.arguments as? [String: Any], let key = args["key"] as? String {
          GMSServices.provideAPIKey(key)
          result(nil)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }
}

// Keep the Flutter scene upright, including iPadOS 26+ windowed scenes.
@objc(PortraitFlutterViewController)
final class PortraitFlutterViewController: FlutterViewController {
  override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
  override var shouldAutorotate: Bool { false }

  @available(iOS 26.0, *)
  override var prefersInterfaceOrientationLocked: Bool { true }
}
