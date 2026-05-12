import SwiftUI

/// Icon set ported from the prototype's `components.jsx`. Stroke-based SF
/// substitutes per the design's note: "No SF Symbols (web), so iconography
/// is geometric stand-ins. Swap to SF when this lands in Xcode." — so we do.
enum AppIcon {
    static func plus(size: CGFloat = 18) -> some View {
        Image(systemName: "plus")
            .font(.system(size: size, weight: .bold))
    }
    static func clock(size: CGFloat = 22) -> some View {
        Image(systemName: "clock")
            .font(.system(size: size, weight: .regular))
    }
    static func tag(size: CGFloat = 20) -> some View {
        Image(systemName: "tag")
            .font(.system(size: size, weight: .regular))
    }
    static func history(size: CGFloat = 20) -> some View {
        Image(systemName: "clock.arrow.circlepath")
            .font(.system(size: size, weight: .regular))
    }
    static func search(size: CGFloat = 20) -> some View {
        Image(systemName: "magnifyingglass")
            .font(.system(size: size, weight: .regular))
    }
    static func close(size: CGFloat = 18) -> some View {
        Image(systemName: "xmark")
            .font(.system(size: size, weight: .bold))
    }
    static func chevRight(size: CGFloat = 14) -> some View {
        Image(systemName: "chevron.right")
            .font(.system(size: size, weight: .semibold))
    }
    static func chevLeft(size: CGFloat = 14) -> some View {
        Image(systemName: "chevron.left")
            .font(.system(size: size, weight: .semibold))
    }
    static func check(size: CGFloat = 22) -> some View {
        Image(systemName: "checkmark")
            .font(.system(size: size, weight: .bold))
    }
    static func warn(size: CGFloat = 16) -> some View {
        Image(systemName: "exclamationmark.triangle")
            .font(.system(size: size, weight: .semibold))
    }
    static func trash(size: CGFloat = 16) -> some View {
        Image(systemName: "trash")
            .font(.system(size: size, weight: .regular))
    }
    /// NFC mark. SF Symbols' `dot.radiowaves.right` reads as an NFC affordance.
    static func nfc(size: CGFloat = 56) -> some View {
        Image(systemName: "dot.radiowaves.right")
            .font(.system(size: size, weight: .regular))
    }
}
