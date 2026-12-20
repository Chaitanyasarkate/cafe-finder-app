import Flutter
import GoogleMaps
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let infoApiKey = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String
    let resolvedKey = (infoApiKey?.isEmpty == false && infoApiKey?.contains("GOOGLE_MAPS_API_KEY") == false)
      ? infoApiKey!
      : "AIzaSyBetoJ8d_FD3uxEVocRxcdZn2I5Wkd7iyQ"
    GMSServices.provideAPIKey(resolvedKey)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
