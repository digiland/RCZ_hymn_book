import SwiftUI

// Liquid Glass on iOS 26 and later, with a close fallback on iOS 18
// (the app still installs on iOS 18.5 for older iPhones).

extension View {
    /// Floating glass capsule, e.g. for the copy toast.
    @ViewBuilder
    func glassCapsule() -> some View {
        if #available(iOS 26, *) {
            glassEffect(.regular, in: .capsule)
        } else {
            background(.regularMaterial, in: .capsule)
        }
    }

    @ViewBuilder
    func glassButtonStyle(prominent: Bool = false) -> some View {
        if #available(iOS 26, *) {
            if prominent { buttonStyle(.glassProminent) } else { buttonStyle(.glass) }
        } else {
            if prominent { buttonStyle(.borderedProminent) } else { buttonStyle(.bordered) }
        }
    }

    /// Tab bar shrinks while scrolling down on iOS 26.
    @ViewBuilder
    func minimizingTabBarOnScroll() -> some View {
        if #available(iOS 26, *) {
            tabBarMinimizeBehavior(.onScrollDown)
        } else {
            self
        }
    }

    /// Glass accessory above the tab bar on iOS 26.1+; nothing earlier (the toolbar button covers it).
    /// iOS 26.0 can't hide it per screen, so it is skipped there rather than covering the reader.
    @ViewBuilder
    func tabAccessory<Content: View>(isEnabled: Bool, @ViewBuilder _ content: () -> Content) -> some View {
        if #available(iOS 26.1, *) {
            tabViewBottomAccessory(isEnabled: isEnabled, content: content)
        } else {
            self
        }
    }

    /// Pinned bar under the navigation bar that content scrolls beneath.
    @ViewBuilder
    func pinnedTopBar<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        if #available(iOS 26, *) {
            safeAreaBar(edge: .top, content: content)
        } else {
            safeAreaInset(edge: .top) { content().background(.bar) }
        }
    }
}

extension View {
    /// Half-height detents suit iPhone; on iPad, where sheets are already a compact card,
    /// they would cut the content off, so the sheet keeps its natural size there.
    @ViewBuilder
    func phoneDetents(_ detents: Set<PresentationDetent>) -> some View {
        if UIDevice.current.userInterfaceIdiom == .phone {
            presentationDetents(detents)
        } else {
            self
        }
    }
}
