import SwiftUI
import Capacitor

public struct CapacitorView: UIViewControllerRepresentable {
    public func makeUIViewController(context: Context) -> CAPBridgeViewController {
        SealViewController()
    }

    public func updateUIViewController(_ vc: CAPBridgeViewController, context: Context) {}
}

/// iOS can leave the page where the keyboard had pushed it, with the title under the clock. The page itself
/// never scrolls, only the parts inside it, so its place is always the top.
final class SealViewController: CAPBridgeViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardGone), name: UIResponder.keyboardDidHideNotification, object: nil)
    }

    @objc private func keyboardGone() {
        webView?.scrollView.setContentOffset(.zero, animated: true)
    }
}
