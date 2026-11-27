//
//  QuranView.swift
//  Quran
//
//  Created by Mohamed Afifi on 5/12/16.
//
//  Quran for iOS is a Quran reading application for iOS.
//  Copyright (C) 2017  Quran.com
//
//  This program is free software: you can redistribute it and/or modify
//  it under the terms of the GNU General Public License as published by
//  the Free Software Foundation, either version 3 of the License, or
//  (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
import NoorUI
import UIKit
import UIx
import ViewConstrainer

@MainActor
protocol QuranViewDelegate: AnyObject {
    func onQuranViewTapped(_ quranView: QuranView)
    /// `point` is in window coordinates.
    func onQuranViewPointerMoved(_ quranView: QuranView, to point: CGPoint, overBars: Bool)
    func canTogglePlayPause(in quranView: QuranView) -> Bool
    func onQuranViewPlayPauseKeyPressed(_ quranView: QuranView)
}

class QuranView: UIView, UIGestureRecognizerDelegate, UINavigationBarDelegate {
    // MARK: Lifecycle

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Not implemented")
    }

    init() {
        super.init(frame: .zero)
        setUp()
    }

    // MARK: Internal

    weak var delegate: QuranViewDelegate?

    /// Whether the system bars show the reader's controls, like in iPhone Duo's vertical bar. The reader's own
    /// navigation bar and audio banner then stay hidden. The banner stays in the hierarchy, transparent, to keep
    /// presenting its sheets and alerts.
    var showsControlsInSystemBars = false {
        didSet {
            guard showsControlsInSystemBars != oldValue else {
                return
            }
            barsVisibilityAnimationID &+= 1
            navigationBar.layer.removeAllAnimations()
            audioView?.layer.removeAllAnimations()
            configureNavigationBarScrollEdgeEffectIfNeeded()
            configureAudioBarScrollEdgeEffectIfNeeded()
            updateNavigationBarVisibility()
            updateAudioBarVisibility()
        }
    }

    var contentView: UIView?

    let navigationBar = UINavigationBar()
    let navigationItem = UINavigationItem()

    /// Presented editors aren't in this responder chain, so they keep space for typing.
    override var keyCommands: [UIKeyCommand]? {
        let commands = super.keyCommands ?? []
        guard canTogglePlayPause else {
            return commands.isEmpty ? nil : commands
        }
        return commands + [playPauseCommand]
    }

    override func layoutSubviews() {
        navigationItem.titleView?.setNeedsLayout()
        super.layoutSubviews()
        configureNavigationBarScrollEdgeEffectIfNeeded()
        configureAudioBarScrollEdgeEffectIfNeeded()
    }

    func position(for bar: UIBarPositioning) -> UIBarPosition {
        .topAttached
    }

    func addWordPointerView(_ wordPointerView: UIView) {
        addAutoLayoutSubview(wordPointerView)
        wordPointerView.vc.edges()
    }

    func addContentView(_ contentView: UIView) {
        self.contentView = contentView
        addAutoLayoutSubview(contentView)
        contentView.vc
            .verticalEdges()
            .horizontalEdges()
        sendSubviewToBack(contentView)
    }

    func addAudioBannerView(_ audioBannerView: UIView) {
        audioView = audioBannerView
        // Toasts, the banner's own included, stay above the audio bar while it shows.
        audioBannerView.keepsToastsAbove = true
        addAutoLayoutSubview(audioBannerView)
        audioBannerView.vc
            .horizontalEdges()
            .bottom()
        updateAudioBarVisibility()
    }

    func setBarsHidden(_ hidden: Bool, animated: Bool = false, completion: (() -> Void)? = nil) {
        let navigationBarStateChanged = navigationBarHidden != hidden
        let audioBarStateChanged = audioBarHidden != hidden
        navigationBarHidden = hidden
        audioBarHidden = hidden
        pointerInteraction?.invalidate()
        guard !showsControlsInSystemBars else {
            // The bars show again from this state when the controls leave the system bars.
            completion?()
            return
        }
        configureNavigationBarScrollEdgeEffectIfNeeded()
        configureAudioBarScrollEdgeEffectIfNeeded()

        barsVisibilityAnimationID &+= 1
        let animationID = barsVisibilityAnimationID
        let animateNavigationBar = prepareBarForVisibilityTransition(
            navigationBar,
            hidden: hidden,
            animated: animated,
            stateChanged: navigationBarStateChanged
        )
        let animateAudioBar = prepareBarForVisibilityTransition(
            audioView,
            hidden: hidden,
            animated: animated,
            stateChanged: audioBarStateChanged
        )
        guard animateNavigationBar || animateAudioBar else {
            completion?()
            return
        }

        animateBarsVisibility(hiding: hidden) {
            if animateNavigationBar {
                self.navigationBar.alpha = hidden ? 0 : 1
            }
            if animateAudioBar {
                self.audioView?.alpha = hidden ? 0 : 1
            }
        } completion: { [weak self] in
            guard let self, barsVisibilityAnimationID == animationID else { return }
            if animateNavigationBar, navigationBarHidden == hidden {
                updateNavigationBarVisibility()
            }
            if animateAudioBar, audioBarHidden == hidden {
                updateAudioBarVisibility()
            }
            completion?()
        }
    }

    func setAudioBarHidden(_ hidden: Bool) {
        audioBarHidden = hidden
        configureAudioBarScrollEdgeEffectIfNeeded()
        audioView?.layer.removeAllAnimations()
        updateAudioBarVisibility()
    }

    func refreshScrollEdgeInteractions() {
        configureNavigationBarScrollEdgeEffectIfNeeded()
        configureAudioBarScrollEdgeEffectIfNeeded()
    }

    @objc
    func onViewTapped(_ sender: UITapGestureRecognizer) {
        if let audioView, audioView.bounds.contains(sender.location(in: audioView)), audioView.isUserInteractionEnabled {
            return
        }
        delegate?.onQuranViewTapped(self)
    }

    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        // On Mac the pointer, not a click, shows the bars.
        guard gestureRecognizer == tapGesture else { return true }
        return !isFirstResponder && !ProcessInfo.processInfo.isMacCatalystApp // dismiss bars only if not first responder
    }

    @objc
    func onPointerHovered(_ sender: UIHoverGestureRecognizer) {
        guard sender.state == .began || sender.state == .changed else {
            return
        }
        // Scrolling moves the pages under a still pointer, so only real pointer moves count.
        let location = sender.location(in: self)
        defer { lastPointerLocation = location }
        guard let last = lastPointerLocation, hypot(location.x - last.x, location.y - last.y) > 1 else {
            return
        }
        let overBars = [navigationBar, audioView].contains { bar in
            guard let bar, bar.alpha > 0 else { return false }
            return bar.bounds.contains(sender.location(in: bar))
        }
        delegate?.onQuranViewPointerMoved(self, to: sender.location(in: nil), overBars: overBars)
    }

    // MARK: Private

    private let tapGesture = UITapGestureRecognizer()
    private var pointerInteraction: UIPointerInteraction?
    private var lastPointerLocation: CGPoint?
    private var audioView: UIView?
    private var navigationBarHidden = false
    private var audioBarHidden = false
    // Prevent an interrupted animation from finalizing a newer visibility request.
    private var barsVisibilityAnimationID = 0
    private var navigationBarScrollEdgeInteraction: (any UIInteraction)?
    private var audioBarScrollEdgeInteraction: (any UIInteraction)?

    private lazy var playPauseCommand: UIKeyCommand = {
        let command = UIKeyCommand(input: " ", modifierFlags: [], action: #selector(toggleRecitation))
        // Otherwise space activates the focused verse.
        command.wantsPriorityOverSystemBehavior = true
        return command
    }()

    private var canTogglePlayPause: Bool {
        guard let delegate, delegate.canTogglePlayPause(in: self) else {
            return false
        }
        return !(findFirstResponder() is UITextInput)
    }

    @objc
    private func toggleRecitation() {
        guard canTogglePlayPause else {
            return
        }
        delegate?.onQuranViewPlayPauseKeyPressed(self)
    }

    private func configureNavigationBarScrollEdgeEffectIfNeeded() {
        guard #available(iOS 26.0, *) else { return }

        guard !navigationBarHidden, !showsControlsInSystemBars,
              let scrollView = contentScrollView()
        else {
            if let interaction = navigationBarScrollEdgeInteraction {
                navigationBar.removeInteraction(interaction)
                navigationBarScrollEdgeInteraction = nil
            }
            return
        }

        let interaction: UIScrollEdgeElementContainerInteraction
        if let existingInteraction = navigationBarScrollEdgeInteraction as? UIScrollEdgeElementContainerInteraction {
            interaction = existingInteraction
        } else {
            interaction = UIScrollEdgeElementContainerInteraction()
            interaction.edge = .top
            navigationBarScrollEdgeInteraction = interaction
            navigationBar.addInteraction(interaction)
        }
        interaction.scrollView = scrollView
    }

    private func configureAudioBarScrollEdgeEffectIfNeeded() {
        guard #available(iOS 26.0, *) else { return }
        guard let audioView else { return }

        guard !audioBarHidden, !showsControlsInSystemBars,
              let scrollView = contentScrollView()
        else {
            if let interaction = audioBarScrollEdgeInteraction {
                audioView.removeInteraction(interaction)
                audioBarScrollEdgeInteraction = nil
            }
            return
        }

        let interaction: UIScrollEdgeElementContainerInteraction
        if let existingInteraction = audioBarScrollEdgeInteraction as? UIScrollEdgeElementContainerInteraction {
            interaction = existingInteraction
        } else {
            interaction = UIScrollEdgeElementContainerInteraction()
            interaction.edge = .bottom
            audioBarScrollEdgeInteraction = interaction
            audioView.addInteraction(interaction)
        }
        interaction.scrollView = scrollView
    }

    private func contentScrollView() -> UIScrollView? {
        guard let contentViewController = contentView?.nearestViewController,
              let pageViewController = contentViewController.findViewController(ofType: UIPageViewController.self),
              let pageView = pageViewController.mostVisibleViewController?.viewIfLoaded
        else {
            return nil
        }

        return pageView.mostVisibleSubview(ofType: UIScrollView.self)
    }

    private func updateNavigationBarVisibility() {
        updateBarVisibility(navigationBar, hidden: navigationBarHidden || showsControlsInSystemBars)
    }

    private func updateAudioBarVisibility() {
        guard showsControlsInSystemBars else {
            updateBarVisibility(audioView, hidden: audioBarHidden)
            audioView?.accessibilityElementsHidden = false
            return
        }
        // Transparent, not hidden, so the banner keeps presenting its sheets and alerts; toasts ignore it.
        audioView?.isHidden = false
        audioView?.alpha = 0
        audioView?.isUserInteractionEnabled = false
        audioView?.accessibilityElementsHidden = true
    }

    /// On Mac the bars fade out slowly once the pointer rests, like a video player's controls.
    private func animateBarsVisibility(hiding: Bool, changes: @escaping () -> Void, completion: @escaping () -> Void) {
        guard hiding, ProcessInfo.processInfo.isMacCatalystApp else {
            NoorAnimation.animate(changes: changes, completion: completion)
            return
        }
        UIView.animate(
            withDuration: 0.5,
            delay: 0,
            options: [.beginFromCurrentState, .curveEaseInOut],
            animations: changes,
            completion: { _ in completion() }
        )
    }

    private func prepareBarForVisibilityTransition(
        _ view: UIView?,
        hidden: Bool,
        animated: Bool,
        stateChanged: Bool
    ) -> Bool {
        guard let view else { return false }
        guard animated, stateChanged else {
            view.layer.removeAllAnimations()
            updateBarVisibility(view, hidden: hidden)
            return false
        }

        if !hidden, view.isHidden {
            view.alpha = 0
        }
        view.isHidden = false
        view.isUserInteractionEnabled = !hidden
        return true
    }

    private func updateBarVisibility(_ view: UIView?, hidden: Bool) {
        view?.isHidden = hidden
        view?.isUserInteractionEnabled = !hidden
        view?.alpha = 1
    }

    private func setUp() {
        clipsToBounds = true
        tapGesture.addTarget(self, action: #selector(onViewTapped(_:)))
        tapGesture.delegate = self
        addGestureRecognizer(tapGesture)
        if ProcessInfo.processInfo.isMacCatalystApp {
            addGestureRecognizer(UIHoverGestureRecognizer(target: self, action: #selector(onPointerHovered(_:))))
            let pointerInteraction = UIPointerInteraction(delegate: self)
            addInteraction(pointerInteraction)
            self.pointerInteraction = pointerInteraction
        }

        // navigation bar
        addAutoLayoutSubview(navigationBar)
        navigationBar.vc.horizontalEdges()
        safeAreaLayoutGuide.topAnchor.constraint(equalTo: navigationBar.topAnchor).isActive = true
        navigationBar.pushItem(navigationItem, animated: false)
        navigationBar.delegate = self
    }
}

/// On Mac the cursor hides with the bars, like a video player, and returns when the pointer moves.
extension QuranView: UIPointerInteractionDelegate {
    func pointerInteraction(_ interaction: UIPointerInteraction, styleFor region: UIPointerRegion) -> UIPointerStyle? {
        navigationBarHidden ? .hidden() : nil
    }
}
