import SwiftUI
import UIKit

/// A typing box with spell check, autocorrect, prediction and smart punctuation
/// all switched off, so the keyboard cannot spell the word for the child.
struct SpellField: UIViewRepresentable {
    @Binding var text: String
    var isActive: Bool
    var textColor: UIColor = .label
    var onSubmit: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.delegate = context.coordinator
        field.font = .systemFont(ofSize: 34, weight: .semibold)
        field.textAlignment = .center
        field.returnKeyType = .done
        field.keyboardType = .asciiCapable
        field.keyboardAppearance = .light
        field.backgroundColor = .clear
        field.tintColor = UIColor(red: 0.96, green: 0.62, blue: 0.11, alpha: 1)
        field.textColor = textColor
        lock(field)
        return field
    }

    func updateUIView(_ field: UITextField, context: Context) {
        context.coordinator.parent = self
        if field.text != text { field.text = text }
        field.textColor = textColor
        lock(field)
        if isActive, !field.isFirstResponder {
            field.becomeFirstResponder()
        } else if !isActive, field.isFirstResponder {
            field.resignFirstResponder()
        }
    }

    private func lock(_ field: UITextField) {
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        field.autocapitalizationType = .none
        field.smartDashesType = .no
        field.smartQuotesType = .no
        field.smartInsertDeleteType = .no
        field.textContentType = .none
        field.inlinePredictionType = .no
        field.passwordRules = nil
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: SpellField
        init(_ parent: SpellField) { self.parent = parent }

        func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
            let current = textField.text ?? ""
            guard let span = Range(range, in: current) else { return false }
            let next = current.replacingCharacters(in: span, with: string)
            textField.text = next
            parent.text = next
            return false
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            parent.onSubmit()
            return false
        }
    }
}
