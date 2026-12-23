import SwiftUI
#if os(iOS)
import UIKit
#endif

/// The tab bar (#40, navigation-final 2.2; F015, F321, B040): an icon with its word, on solid ground, so nothing shows
/// through and nobody has to guess a symbol. A tap on the open tab goes back to its first page, then to the top.
struct WordTabBar: View {
    @Binding var selection: AppTab
    let items: [(tab: AppTab, title: String, symbol: String)]
    @Namespace private var pill
    /// 11 pt, up to 15 at the largest text sizes; a long press shows it big.
    @ScaledMetric(relativeTo: .caption2) private var word: CGFloat = 11
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The four areas in their order. Names come from `AreaNames`, so a passed name test is one line there.
    static let areas: [(tab: AppTab, title: String, symbol: String)] = [
        (.today, AreaNames.home, "house.fill"),
        // One person, not two: two figures read as "a second person".
        (.academy, AreaNames.body, "figure.stand"),
        (.campus, AreaNames.campus, "book"),
        (.workout, AreaNames.workout, "figure.strengthtraining.traditional"),
    ]

    /// What the pages keep free under them: the bar, its lift, and 24 pt of air.
    static let height: CGFloat = 68
    static let lift: CGFloat = 2

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.tab) { item in cell(item) }
        }
        .padding(4)
        .frame(maxWidth: 420)
        .background { Capsule().fill(AppTheme.solid) }
        .overlay { Capsule().strokeBorder(AppTheme.hairline, lineWidth: 1) }
        .shadow(color: .black.opacity(0.12), radius: 20, x: 0, y: 10)
        .padding(.horizontal, Layout.page)
        .modifier(TabTick(selection: selection))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("tab.bar")
    }

    private func cell(_ item: (tab: AppTab, title: String, symbol: String)) -> some View {
        let selected = selection == item.tab
        return Button {
            if selected {
                TabTop.goUp()
            } else {
                withAnimation(reduceMotion ? nil : .smooth(duration: 0.3)) { selection = item.tab }
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: item.symbol)
                    .font(.system(size: 20, weight: .regular))
                    .frame(height: 24)
                Text(item.title)
                    .font(.system(size: min(word, 15), weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(selected ? AppTheme.onAccent : AppTheme.secondaryText)
            .padding(.horizontal, 2)
            .frame(maxWidth: .infinity, minHeight: 60)
            .background {
                if selected {
                    Capsule().fill(AppTheme.accent).matchedGeometryEffect(id: "selected", in: pill)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.pressable)
        .modifier(LargeTabContent(title: item.title, symbol: item.symbol))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.title)
        .accessibilityHint(selected ? AppLanguage.t("Goes back to the top") : "")
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("tab.\(item.tab)")
    }
}

/// A long press shows the tab big at the accessibility text sizes, as the system bar does.
private struct LargeTabContent: ViewModifier {
    let title: String
    let symbol: String
    func body(content: Content) -> some View {
        #if os(iOS)
        content.accessibilityShowsLargeContentViewer { Label(title, systemImage: symbol) }
        #else
        content
        #endif
    }
}

/// The selection tick when the tab changes (phone only).
private struct TabTick: ViewModifier {
    let selection: AppTab
    func body(content: Content) -> some View {
        #if os(iOS) && !APP_EXTENSION
        content.sensoryFeedback(Haptics.pick, trigger: selection)
        #else
        content
        #endif
    }
}

/// A tap on the tab that is already open: back to its first page; already there, to the top. It finds the page's own
/// navigation and scroll view the way the system's bar does, so no page needs code for it.
@MainActor
enum TabTop {
    static func goUp() {
        #if os(iOS) && !APP_EXTENSION
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }),
              let root = (scene.keyWindow ?? scene.windows.first)?.rootViewController else { return }
        let page = first(UITabBarController.self, in: root)?.selectedViewController ?? root
        if let stack = first(UINavigationController.self, in: page), stack.viewControllers.count > 1 {
            stack.popToRootViewController(animated: !Motion.reduced)
            return
        }
        guard let scroll = pageScroll(in: page.view) else { return }
        scroll.setContentOffset(CGPoint(x: scroll.contentOffset.x, y: -scroll.adjustedContentInset.top), animated: !Motion.reduced)
        #endif
    }

    /// A sheet or full-screen page stands over the tabs.
    static var somethingIsOpen: Bool {
        #if os(iOS) && !APP_EXTENSION
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .contains { ($0.keyWindow ?? $0.windows.first)?.rootViewController?.presentedViewController != nil }
        #else
        false
        #endif
    }

    #if os(iOS) && !APP_EXTENSION
    private static func first<T: UIViewController>(_ type: T.Type, in controller: UIViewController) -> T? {
        if let found = controller as? T { return found }
        for child in controller.children {
            if let found = first(type, in: child) { return found }
        }
        return nil
    }

    /// The page's own vertical scroll view: the first one (outermost) that fills most of the page. Rows that scroll
    /// sideways are too low to count.
    private static func pageScroll(in page: UIView) -> UIScrollView? {
        var queue: [UIView] = [page]
        for _ in 0..<4000 {
            guard !queue.isEmpty else { return nil }
            let view = queue.removeFirst()
            if let scroll = view as? UIScrollView, scroll.isScrollEnabled, !scroll.isHidden, scroll.bounds.height > page.bounds.height * 0.5,
               scroll.contentSize.width <= scroll.bounds.width + 1 { return scroll }
            queue.append(contentsOf: view.subviews)
        }
        return nil
    }
    #endif
}

/// The system tab bar is hidden (`WordTabBar` stands instead); every tab keeps its room at the bottom.
struct FloatingTabBarSpace: ViewModifier {
    /// False only for a tab without the bar (none now).
    var reserve = true

    func body(content: Content) -> some View {
        #if os(iOS)
        content
            .toolbar(.hidden, for: .tabBar)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Color.clear.frame(height: reserve ? WordTabBar.height + WordTabBar.lift : 0).allowsHitTesting(false)
            }
        #else
        content
        #endif
    }
}
