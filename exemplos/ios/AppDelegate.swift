import Flutter
import UIKit
import batepontobrownfield

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterStreamHandler {
  private var sink: FlutterEventSink?
  private var latest: [AnyHashable: Any]?
  private var observer: NSObjectProtocol?

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    if let latest = latest { events(latest) }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }

  deinit {
    if let observer = observer { NotificationCenter.default.removeObserver(observer) }
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    guard let host = window?.rootViewController as? FlutterViewController else {
      return false
    }
    observer = NotificationCenter.default.addObserver(
      forName: Notification.Name("com.pontotel.bateponto.context"), object: nil, queue: .main
    ) { [weak self] notification in
      self?.latest = notification.userInfo
      self?.sink?(notification.userInfo)
    }
    FlutterEventChannel(name: "com.pontotel.bateponto/context", binaryMessenger: host.binaryMessenger)
      .setStreamHandler(self)
    FlutterMethodChannel(name: "com.pontotel.bateponto/sdk", binaryMessenger: host.binaryMessenger)
      .setMethodCallHandler { [weak host] call, result in
        guard call.method == "open" else { return result(FlutterMethodNotImplemented) }
        guard let host = host, host.presentedViewController == nil else {
          return result(FlutterError(code: "unavailable", message: "Tela indisponível", details: nil))
        }
        guard ReactNativeHostManager.canUseEmbeddedFirebase() else {
          return result(FlutterError(code: "firebase_configuration",
                                     message: "Configuração Firebase incompatível com o SDK.", details: nil))
        }
        ReactNativeHostManager.shared.initialize()
        let screen = ReactNativeViewController()
        screen.navigationItem.rightBarButtonItem = UIBarButtonItem(
          systemItem: .close, primaryAction: UIAction { [weak screen] _ in
            screen?.dismiss(animated: true)
          })
        let navigation = UINavigationController(rootViewController: screen)
        navigation.modalPresentationStyle = .fullScreen
        host.present(navigation, animated: true)
        result(nil)
      }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
