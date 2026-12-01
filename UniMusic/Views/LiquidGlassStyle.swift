import SwiftUI

/// Adaptive iOS 26 Liquid Glass surface modifier.
/// Uses native `.glassEffect(...)` automatically when built with Xcode 26 / iOS 26 SDK,
/// and provides a translucent specular glass fallback on earlier iOS/SDK versions.
struct LiquidGlassSurface<S: InsettableShape>: ViewModifier {
    let shape: S
    let interactive: Bool
    let tintColor: Color?

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            if interactive {
                content
                    .background(tintOverlay)
                    .glassEffect(.regular.interactive(), in: shape)
            } else {
                content
                    .background(tintOverlay)
                    .glassEffect(.regular, in: shape)
            }
        } else {
            fallbackGlass(content)
        }
        #else
        fallbackGlass(content)
        #endif
    }

    @ViewBuilder
    private var tintOverlay: some View {
        if let tintColor {
            shape.fill(tintColor.opacity(0.14))
        } else {
            Color.clear
        }
    }

    @ViewBuilder
    private func fallbackGlass(_ content: Content) -> some View {
        content
            .background {
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    if let tintColor {
                        shape.fill(tintColor.opacity(0.12))
                    }
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.65),
                                Color.white.opacity(0.18),
                                Color.white.opacity(0.06),
                                Color.white.opacity(0.32)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.9
                    )
                }
            }
            .shadow(color: Color.black.opacity(0.12), radius: 14, x: 0, y: 6)
    }
}

extension View {
    func liquidGlass<S: InsettableShape>(
        in shape: S,
        interactive: Bool = false,
        tint: Color? = nil
    ) -> some View {
        modifier(LiquidGlassSurface(shape: shape, interactive: interactive, tintColor: tint))
    }

    func liquidGlassCapsule(interactive: Bool = true, tint: Color? = nil) -> some View {
        liquidGlass(in: Capsule(), interactive: interactive, tint: tint)
    }

    func liquidGlassRoundedRect(
        cornerRadius: CGFloat = 22,
        interactive: Bool = false,
        tint: Color? = nil
    ) -> some View {
        liquidGlass(
            in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous),
            interactive: interactive,
            tint: tint
        )
    }
}
