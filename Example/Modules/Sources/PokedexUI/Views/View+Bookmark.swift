import SwiftUI

extension View {
    package func bookmarkFailureAlert(isPresented: Binding<Bool>) -> some View {
        alert(.collectionUpdateFailed, isPresented: isPresented) {
            Button(.confirmAlert, role: .cancel) {}
        }
    }
}
