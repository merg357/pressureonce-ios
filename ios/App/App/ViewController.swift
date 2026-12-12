import UIKit
import Capacitor

/// Bridge view controller for PressureOnce. Registers the app-local
/// PressureOnceBridgePlugin plugin before the page loads.
class ViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        bridge?.registerPluginInstance(PressureOnceBridgePlugin())
    }
}
