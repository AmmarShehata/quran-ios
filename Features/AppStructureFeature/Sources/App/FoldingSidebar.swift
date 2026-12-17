//
//  FoldingSidebar.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import SwiftUI
import UIKit

/// Folds the Mac sidebar down to its icons. UIKit's sidebar only shows or hides, so while folded it's hidden and a
/// `SidebarRail` takes its place.
@available(iOS 18.0, *)
@MainActor
final class FoldingSidebar: NSObject, UITabBarController.Sidebar.Delegate, UIGestureRecognizerDelegate {
    // MARK: Lifecycle

    init(
        tabBarController: UITabBarController,
        select: @escaping (UIViewController) -> Void,
        openSettings: @escaping () -> Void
    ) {
        self.tabBarController = tabBarController
        self.select = select
        self.openSettings = openSettings
        super.init()

        let bottomBar = SidebarBottomBar(openSettings: openSettings, fold: { [weak self] in self?.toggle() })
        let bottomBarHost = UIHostingController(rootView: bottomBar)
        bottomBarHost.sizingOptions = .intrinsicContentSize
        bottomBarHost.view.backgroundColor = .clear
        self.bottomBarHost = bottomBarHost
        tabBarController.sidebar.bottomBarView = bottomBarHost.view
        tabBarController.sidebar.delegate = self

        let edgeDrag = UIPanGestureRecognizer(target: self, action: #selector(edgeDragged(_:)))
        edgeDrag.cancelsTouchesInView = false
        edgeDrag.delegate = self
        tabBarController.view.addGestureRecognizer(edgeDrag)
    }

    // MARK: Internal

    /// The reader takes the whole window: neither the sidebar nor the rail shows beside it.
    var isReading = false {
        didSet { update() }
    }

    var isFolded: Bool { fold.isFolded }

    func toggle() {
        fold.toggle()
        SidebarPreferences.shared.isFolded = fold.isFoldedByUser
        update()
    }

    func setWindowWidth(_ width: CGFloat) {
        let wasFolded = fold.isFolded
        fold.setWindowWidth(width)
        if fold.isFolded != wasFolded {
            update()
        }
    }

    /// Shows the sidebar, the rail or neither, with the rail's sections up to date.
    func update() {
        guard let tabBarController else { return }
        let hidesSidebar = isReading || fold.isFolded
        if tabBarController.sidebar.isHidden != hidesSidebar {
            isUpdating = true
            tabBarController.sidebar.isHidden = hidesSidebar
            isUpdating = false
        }
        setRailShown(fold.isFolded && !isReading, in: tabBarController)
    }

    /// Folds the sidebar once its edge is dragged closer to the rail's width than to its own. UIKit resizes the
    /// sidebar with the pointer but stops at a minimum width, so beyond that the pointer leaves the edge behind.
    func dragEdge(to position: CGFloat, sidebarWidth: CGFloat) {
        guard !isReading, !fold.isFolded, position < (sidebarWidth + SidebarRail.width) / 2 else { return }
        toggle()
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard !isReading, !fold.isFolded, let view = gestureRecognizer.view else { return false }
        return abs(distanceFromLeadingEdge(touch.location(in: view), in: view) - sidebarWidth) <= edgeHitSlop
    }

    /// Runs beside UIKit's own drag, which resizes the sidebar.
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }

    func tabBarController(
        _ tabBarController: UITabBarController,
        sidebarVisibilityWillChange sidebar: UITabBarController.Sidebar,
        animator: any UITabBarController.Sidebar.Animating
    ) {
        guard !isUpdating else { return }
        // UIKit changed it on its own. Where it hides the sidebar, fold it instead.
        Task { [weak self] in
            guard let self, let sidebar = self.tabBarController?.sidebar else { return }
            if sidebar.isHidden, !isReading, !fold.isFolded {
                toggle()
            } else {
                update()
            }
        }
    }

    // MARK: Private

    private weak var tabBarController: UITabBarController?
    private let select: (UIViewController) -> Void
    private let openSettings: () -> Void
    private var fold = SidebarFold(isFoldedByUser: SidebarPreferences.shared.isFolded)
    private var isUpdating = false
    private var railHost: UIHostingController<SidebarRail>?
    /// Keeps the bottom bar's SwiftUI host alive; the sidebar holds only its view.
    private var bottomBarHost: UIViewController?

    /// How far from the sidebar's edge a drag of it can start.
    private let edgeHitSlop: CGFloat = 8

    /// The space the sidebar takes from the section beside it.
    private var sidebarWidth: CGFloat {
        guard let view = tabBarController?.selectedViewController?.view else { return 0 }
        return view.effectiveUserInterfaceLayoutDirection == .rightToLeft ? view.safeAreaInsets.right : view.safeAreaInsets.left
    }

    private func distanceFromLeadingEdge(_ point: CGPoint, in view: UIView) -> CGFloat {
        view.effectiveUserInterfaceLayoutDirection == .rightToLeft ? view.bounds.width - point.x : point.x
    }

    @objc
    private func edgeDragged(_ recognizer: UIPanGestureRecognizer) {
        guard recognizer.state == .changed, let view = recognizer.view else { return }
        dragEdge(to: distanceFromLeadingEdge(recognizer.location(in: view), in: view), sidebarWidth: sidebarWidth)
    }

    private func setRailShown(_ isShown: Bool, in tabBarController: UITabBarController) {
        railHost?.view.isHidden = !isShown
        // The sections make room for the rail as they do for the full sidebar.
        let inset = isShown ? SidebarRail.width : 0
        let isRightToLeft = tabBarController.view.effectiveUserInterfaceLayoutDirection == .rightToLeft
        for section in tabBarController.viewControllers ?? [] {
            section.additionalSafeAreaInsets = UIEdgeInsets(
                top: 0,
                left: isRightToLeft ? 0 : inset,
                bottom: 0,
                right: isRightToLeft ? inset : 0
            )
        }
        guard isShown else { return }

        let rail = makeRail(for: tabBarController)
        if let railHost {
            railHost.rootView = rail
            tabBarController.view.bringSubviewToFront(railHost.view)
        } else {
            addRail(rail, to: tabBarController)
        }
    }

    private func addRail(_ rail: SidebarRail, to tabBarController: UITabBarController) {
        let host = UIHostingController(rootView: rail)
        railHost = host
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        let view: UIView = tabBarController.view
        // Not a child view controller: the tab bar controller's children are its sections.
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            host.view.widthAnchor.constraint(equalToConstant: SidebarRail.width),
        ])
    }

    private func makeRail(for tabBarController: UITabBarController) -> SidebarRail {
        let sections = tabBarController.viewControllers ?? []
        return SidebarRail(
            sections: sections.map {
                SidebarRail.Section(title: $0.tabBarItem.title ?? "", image: $0.tabBarItem.image ?? UIImage())
            },
            selectedIndex: tabBarController.selectedIndex,
            topInset: tabBarController.view.window?.safeAreaInsets.top ?? 0,
            select: { [weak self] index in self?.select(sections[index]) },
            expand: { [weak self] in self?.toggle() },
            openSettings: openSettings
        )
    }
}
