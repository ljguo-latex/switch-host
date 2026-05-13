import AppKit
import SwiftUI

/// Attaches a native AppKit double-click gesture recognizer so it never
/// interferes with SwiftUI List row-selection handling.
struct DoubleClickModifier: ViewModifier {
    let action: () -> Void

    func body(content: Content) -> some View {
        content.background(
            DoubleClickView(action: action)
                .allowsHitTesting(false)   // visual layer only; AppKit GR handles events
        )
    }
}

private struct DoubleClickView: NSViewRepresentable {
    let action: () -> Void

    func makeNSView(context: Context) -> _DoubleClickNSView {
        let v = _DoubleClickNSView()
        v.action = action
        return v
    }

    func updateNSView(_ view: _DoubleClickNSView, context: Context) {
        view.action = action
    }
}

final class _DoubleClickNSView: NSView {
    var action: (() -> Void)?

    override init(frame: NSRect) {
        super.init(frame: frame)
        let gr = NSClickGestureRecognizer(target: self, action: #selector(handle))
        gr.numberOfClicksRequired = 2
        // Allow subviews (toggles etc.) to also receive clicks simultaneously
        gr.delaysPrimaryMouseButtonEvents = false
        addGestureRecognizer(gr)
    }

    required init?(coder: NSCoder) { fatalError() }

    @objc private func handle() { action?() }
}

extension View {
    func onDoubleClick(perform action: @escaping () -> Void) -> some View {
        modifier(DoubleClickModifier(action: action))
    }
}
