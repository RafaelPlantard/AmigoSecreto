import SwiftUI
import UIKit

/// Text field whose Return key submits without dismissing the keyboard,
/// so the host can type name after name without the keyboard flickering.
struct NameEntryField: UIViewRepresentable {
    @Binding var text: String
    let placeholder: String
    var autofocus = false
    var onEditingChanged: (Bool) -> Void = { _ in }
    /// Returns true when the name was accepted, so the field clears.
    let onSubmit: () -> Bool

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.delegate = context.coordinator
        field.placeholder = placeholder
        field.font = Self.roundedFont
        field.adjustsFontForContentSizeCategory = true
        field.textColor = UIColor(Theme.ink)
        field.tintColor = UIColor(Theme.brandRed)
        field.autocapitalizationType = .words
        field.autocorrectionType = .no
        field.textContentType = .name
        field.returnKeyType = .next
        field.clearButtonMode = .whileEditing
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        let toolbar = UIToolbar()
        toolbar.items = [
            UIBarButtonItem(systemItem: .flexibleSpace),
            UIBarButtonItem(title: String(localized: "Pronto"), style: .done, target: field, action: #selector(UIResponder.resignFirstResponder)),
        ]
        toolbar.sizeToFit()
        toolbar.tintColor = UIColor(Theme.brandRed)
        field.inputAccessoryView = toolbar
        if autofocus {
            Task { @MainActor in field.becomeFirstResponder() }
        }
        return field
    }

    func updateUIView(_ field: UITextField, context: Context) {
        context.coordinator.parent = self
        if field.text != text { field.text = text }
    }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    private static var roundedFont: UIFont {
        let base = UIFont.preferredFont(forTextStyle: .title3)
        let descriptor = base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor
        return UIFontMetrics(forTextStyle: .title3).scaledFont(for: UIFont(descriptor: descriptor, size: 20))
    }

    @MainActor
    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: NameEntryField

        init(parent: NameEntryField) { self.parent = parent }

        @objc func changed(_ field: UITextField) {
            parent.text = field.text ?? ""
        }

        func textFieldShouldReturn(_ field: UITextField) -> Bool {
            parent.text = field.text ?? ""
            if parent.onSubmit() { field.text = "" }
            return false
        }

        func textFieldDidBeginEditing(_ field: UITextField) { parent.onEditingChanged(true) }

        func textFieldDidEndEditing(_ field: UITextField) { parent.onEditingChanged(false) }
    }
}
