//
//  WordPointerViewController.swift
//  Quran
//
//  Created by Afifi, Mohamed on 4/13/19.
//  Copyright © 2019 Quran.com. All rights reserved.
//

import NoorUI
import Popover_OC
import UIKit
import UIx
import VLogging

public final class WordPointerViewController: UIViewController {
    // MARK: Lifecycle

    init(viewModel: WordPointerViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: Public

    override public func loadView() {
        let imageView = UIImageView()
        imageView.image = NoorImage.pointer.uiImage.withRenderingMode(.alwaysTemplate)

        imageView.layer.shadowColor = UIColor.systemGray.cgColor
        imageView.layer.shadowOpacity = 0.6
        imageView.layer.shadowRadius = 3
        imageView.layer.shadowOffset = CGSize(width: 1, height: 1)

        pointer = UIView()

        pointer.addAutoLayoutSubview(imageView)
        imageView.vc.center()

        let view = ByPassTouchesView()
        view.catchTouchesView = pointer
        view.isHidden = true

        view.addAutoLayoutSubview(pointer)
        pointer.vc.size(by: 44)
        pointerTop = pointer.vc.top().constraint
        pointerLeft = pointer.vc.left().constraint

        // magnifying glass
        magnifyingGlass = MagnifyingGlass()
        magnifyingGlass.frame = CGRect(x: 0, y: 0, width: 100, height: 100)
        magnifyingGlass.isHidden = true
        view.addSubview(magnifyingGlass)

        self.view = view
    }

    override public func viewDidLoad() {
        super.viewDidLoad()

        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(onPanned(_:)))
        view.addGestureRecognizer(panGesture)
    }

    // MARK: - Actions

    public func hideWordPointer(completion: @escaping () -> Void) {
        if isMac {
            pointWord(at: nil)
            completion()
            return
        }
        animateOut(completion: completion)
    }

    public func showWordPointer(referenceView: UIView) {
        // On Mac the cursor is the pointer, so there's nothing to drag and nothing to catch clicks.
        if isMac {
            pointer.isHidden = true
            (view as? ByPassTouchesView)?.catchTouchesView = nil
            view.isHidden = false
            return
        }
        animateIn(referenceView: referenceView)
    }

    /// Shows the translation of the word at `point`, in window coordinates, as the Mac cursor moves.
    /// `nil`, or a point off any word, hides it.
    public func pointWord(at point: CGPoint?) {
        panningTask?.cancel()
        guard let point else {
            hideWordPopover()
            viewModel.unhighlightWord()
            return
        }
        panningTask = Task {
            let localPoint = view.convert(point, from: nil)
            switch await viewModel.viewPanned(to: point) {
            case .none:
                break
            case .hidePopover:
                hideWordPopover()
            case .showPopover(let text):
                if let frame = viewModel.selectedWordFrame {
                    showWordPopover(text: text, over: view.convert(frame, from: nil))
                } else {
                    showWordPopover(text: text, at: localPoint)
                }
            }
        }
    }

    // MARK: - Layout

    override public func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        guard pointerParentSize != .zero else {
            return
        }

        if pointerParentSize != container.bounds.size {
            let previousSize = pointerParentSize
            setPointerTop(pointer.frame.minY * container.bounds.height / previousSize.height)
            // pointer.frame still has the previous layout, so compare it with the previous width.
            // A size change may be a rotation or, on iPhone Duo, a fold that keeps the orientation.
            if pointer.frame.minX > previousSize.width / 2 {
                setPointerLeft(maxX - pointer.bounds.width)
            } else {
                setPointerLeft(minX)
            }
        }
    }

    // MARK: Internal

    var panningTask: Task<Void, Never>?

    func moveMagnifyingGlass(to point: CGPoint) {
        magnifyingGlass?.touchPoint = point
        magnifyingGlass?.center = CGPoint(x: point.x, y: point.y + (lookingUpward(point) ? 40 : -40))
    }

    // MARK: - Word Popover

    func showWordPopover(text: String, at point: CGPoint) {
        let isUpward = lookingUpward(point)
        // A finger covers the word, so the bubble keeps clear of it; a cursor doesn't.
        let offset: CGFloat = isMac ? 25 : 70
        let newPoint = CGPoint(x: point.x, y: point.y + (isUpward ? offset : -offset))
        let action = PopoverAction(image: nil, title: text, handler: nil)
        popover.backgroundColor = view.tintColor
        popover.show(to: newPoint, isUpward: isUpward, with: [action])
    }

    /// Centres the bubble just above the word, or just below it near the top.
    func showWordPopover(text: String, over wordFrame: CGRect) {
        let isUpward = lookingUpward(wordFrame.origin)
        let point = CGPoint(x: wordFrame.midX, y: isUpward ? wordFrame.maxY : wordFrame.minY)
        let action = PopoverAction(image: nil, title: text, handler: nil)
        popover.backgroundColor = view.tintColor
        popover.show(to: point, isUpward: isUpward, with: [action])
    }

    func hideWordPopover() {
        popover.hideNoAnimation()
    }

    // MARK: Private

    private enum GestureState {
        case began
        case changed(translation: CGPoint)
        case ended(velocity: CGPoint)
    }

    private let viewModel: WordPointerViewModel
    private let isMac = ProcessInfo.processInfo.isMacCatalystApp

    // For word translation
    private lazy var popover: PopoverView = {
        let popover = PopoverView(view: container)
        popover.titleColor = .onAccent
        popover.showsBorder = false
        return popover
    }()

    private var pointerTop: NSLayoutConstraint!
    private var pointerLeft: NSLayoutConstraint!
    private var pointer: UIView!

    private var pointerParentSize: CGSize = .zero

    private var startPointerPosition: CGPoint = .zero

    private var magnifyingGlass: MagnifyingGlass! {
        didSet { oldValue?.removeFromSuperview() }
    }

    private var container: UIView { view }

    private var borderInsets: NSDirectionalEdgeInsets {
        // TODO: Use the containing window
        view.window?.directionalSafeAreaInsets ?? .zero
    }

    private var minX: CGFloat {
        borderInsets.leading
    }

    private var maxX: CGFloat {
        container.bounds.width - borderInsets.trailing
    }

    private func setPointerTop(_ value: CGFloat) {
        pointerTop.constant = value
        pointerParentSize = container.bounds.size
    }

    private func setPointerLeft(_ value: CGFloat) {
        pointerLeft.constant = value
    }

    @objc
    private func onPanned(_ gesture: UIPanGestureRecognizer) {
        guard let state = makeGestureState(gesture) else {
            return
        }
        panningTask?.cancel()
        panningTask = Task {
            await asyncOnPanned(state: state)
        }
    }

    private func makeGestureState(_ gesture: UIPanGestureRecognizer) -> GestureState? {
        switch gesture.state {
        case .began:
            logger.debug("Started pointer dragging")
            return .began
        case .changed:
            let translation = gesture.translation(in: container)
            logger.debug("Pointer dragged to new position \(translation)")
            return .changed(translation: translation)
        case .ended, .cancelled, .failed:
            logger.debug("Ended pointer dragging \(gesture.state.rawValue)")
            let velocity = gesture.velocity(in: container)
            return .ended(velocity: velocity)
        case .possible:
            return nil
        @unknown default:
            fatalError("Unimplemented case")
        }
    }

    private func asyncOnPanned(state: GestureState) async {
        switch state {
        case .began:
            viewModel.viewPanBegan()
            startPointerPosition = CGPoint(x: pointer.frame.minX, y: pointer.frame.minY)

        case .changed(let translation):
            setPointerTop(startPointerPosition.y + translation.y)
            setPointerLeft(startPointerPosition.x + translation.x)
            container.layoutIfNeeded()

            let arrowPoint = CGPoint(x: pointer.frame.maxX - 15, y: pointer.frame.minY + 15)

            showMagnifyingGlassIfNeeded()
            moveMagnifyingGlass(to: arrowPoint)
            let globalPoint = view.convert(arrowPoint, to: nil)
            let status = await viewModel.viewPanned(to: globalPoint)
            switch status {
            case .none:
                break
            case .hidePopover:
                hideWordPopover()
            case .showPopover(let text):
                showWordPopover(text: text, at: arrowPoint)
            }

        case .ended(let velocity):
            hideMangifyingGlass()
            hideWordPopover()
            viewModel.unhighlightWord()

            let goLeft: Bool = if abs(velocity.x) > 100 {
                velocity.x < 0
            } else {
                pointer.center.x < container.bounds.width / 2
            }

            let finalY = max(10, min(container.bounds.height - pointer.bounds.height, velocity.y * 0.3 + pointer.frame.minY))
            let finalX = goLeft ? minX : maxX - pointer.bounds.width

            let y = finalY - pointer.frame.minY
            let x = finalX - pointer.frame.minX
            let springVelocity = abs(velocity.x) / sqrt(x * x + y * y)

            setPointerTop(finalY)
            setPointerLeft(finalX)
            UIView.animate(
                withDuration: 0.5,
                delay: 0,
                usingSpringWithDamping: 0.7,
                initialSpringVelocity: springVelocity,
                options: [],
                animations: {
                    self.container.layoutIfNeeded()
                },
                completion: nil
            )
        }
    }

    // MARK: - Animation

    private func animateIn(referenceView: UIView) {
        magnifyingGlass.viewToMagnify = referenceView
        view.isHidden = false

        // initial position
        container.layoutIfNeeded()
        setPointerTop(container.bounds.height)
        setPointerLeft(container.bounds.width / 2)
        container.layoutIfNeeded()

        // final position
        setPointerTop(container.bounds.height / 4)
        setPointerLeft(minX)
        UIView.animate(
            withDuration: 0.5,
            delay: 0,
            usingSpringWithDamping: 0.7,
            initialSpringVelocity: 0,
            animations: {
                self.container.layoutIfNeeded()
            },
            completion: nil
        )
    }

    private func animateOut(completion: @escaping () -> Void) {
        let finalY = container.bounds.height + 200
        setPointerTop(finalY)
        setPointerLeft(container.bounds.width / 2)
        UIView.animate(
            withDuration: 0.5,
            delay: 0,
            usingSpringWithDamping: 0.7,
            initialSpringVelocity: 0,
            animations: {
                self.container.layoutIfNeeded()
            },
            completion: { _ in
                if self.pointerTop?.constant == finalY {
                    completion()
                }
            }
        )
    }

    // MARK: - Magnifying Glass

    private func showMagnifyingGlassIfNeeded() {
        if magnifyingGlass.isHidden {
            magnifyingGlass.isHidden = false
            pointer.isHidden = true
        }
    }

    private func hideMangifyingGlass() {
        magnifyingGlass.isHidden = true
        pointer.isHidden = false
    }

    private func lookingUpward(_ point: CGPoint) -> Bool {
        point.y < 130
    }
}
