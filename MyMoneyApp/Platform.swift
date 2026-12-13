import SwiftUI

/// Small helpers so the same code builds for iPhone and Mac.
extension View {
    func decimalKeyboard() -> some View {
        #if os(iOS)
        self.keyboardType(.decimalPad)
        #else
        self
        #endif
    }

    func inlineTitle() -> some View {
        #if os(iOS)
        self.navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

    func sheetSize() -> some View {
        #if os(macOS)
        self.frame(minWidth: 340, minHeight: 300)
        #else
        self
        #endif
    }
}
