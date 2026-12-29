import SwiftUI

extension View {
    /// Liquid Glass where available, a material otherwise
    @ViewBuilder
    func aiGlass<S: Shape>(_ shape: S, tint: Color? = nil) -> some View {
        if #available(iOS 26.0, macOS 26.0, tvOS 26.0, *), AppChrome.usesGlass {
            glassEffect(tint.map { Glass.regular.tint($0) } ?? .regular, in: shape)
        } else if let tint {
            background(tint, in: shape)
        } else {
            background(.regularMaterial, in: shape)
                .overlay(shape.stroke(Color.secondary.opacity(0.2)))
        }
    }
}
