import SwiftUI

package struct ___VARIABLE_productName___Screen: View {
    @State private var model = ___VARIABLE_productName___ViewModel()

    package var body: some View {
        VStack {
            Text("___VARIABLE_productName___")
            Stepper(value: $model.quantity, in: 1...10) {
                Text(model.quantity, format: .number)
            }
            Button("Reset", action: model.reset)
                .disabled(!model.hasChanges)
        }
        .padding()
    }
}

#Preview {
    ___VARIABLE_productName___Screen()
}
