//
//  PreviewWindowController.swift
//  Yippy
//
//  Created by Matthew Davidson on 19/11/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa
import RxSwift
import RxRelay

class PreviewWindowController: NSWindowController {
    
    var previewTextViewController: PreviewTextViewController!
    var previewImageViewController: PreviewImageViewController!
    var previewQLViewController: PreviewQLViewController!
    
    var disposeBag = DisposeBag()
    
    var previewItem: HistoryItem?
    
    private var localMouseMonitor: Any?
    private var localInputMonitor: Any?
    private var globalMouseMonitor: Any?
    private var backdropWindow: NSWindow?
    private var zoomHintImageView: NSImageView?
    private var zoomHintHideWorkItem: DispatchWorkItem?
    
    deinit {
        zoomHintHideWorkItem?.cancel()
        stopMouseMonitors()
        backdropWindow?.orderOut(nil)
    }
    
    private static func createPreviewViewController<T>() -> T where T: PreviewViewController {
        let storyboard = NSStoryboard(name: NSStoryboard.Name("Main"), bundle: nil)
        guard let controller = storyboard.instantiateController(withIdentifier: T.identifier) as? T else {
            fatalError("Failed to load \(T.identifier) of type \(T.self) from the Main storyboard.")
        }
        return controller
    }
    
    static func create() -> PreviewWindowController {
        let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: true)
        window.level = NSWindow.Level(NSWindow.Level.mainMenu.rawValue - 1)
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        let previewWC = PreviewWindowController(window: window)
        let (backdrop, hintView) = createBackdropWindow()
        previewWC.backdropWindow = backdrop
        previewWC.zoomHintImageView = hintView
        
        previewWC.previewTextViewController = createPreviewViewController()
        previewWC.previewImageViewController = createPreviewViewController()
        previewWC.previewQLViewController = createPreviewViewController()
        
        State.main.showsRichText.distinctUntilChanged().subscribe(onNext: previewWC.onShowsRichText).disposed(by: previewWC.disposeBag)
        
        return previewWC
    }

    private static func createBackdropWindow() -> (NSWindow, NSImageView) {
        let backdrop = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: true)
        backdrop.level = NSWindow.Level(NSWindow.Level.mainMenu.rawValue - 1)
        backdrop.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        backdrop.isOpaque = false
        backdrop.backgroundColor = .clear
        backdrop.hasShadow = false

        let glassView = NSVisualEffectView(frame: .zero)
        glassView.autoresizingMask = [.width, .height]
        glassView.blendingMode = .behindWindow
        glassView.material = .hudWindow
        glassView.state = .active
        glassView.alphaValue = 1.0
        backdrop.contentView = glassView

        let hintView = NSImageView(frame: .zero)
        hintView.image = NSImage(named: NSImage.Name("fingers-zoom"))
        hintView.imageScaling = .scaleProportionallyUpOrDown
        hintView.contentTintColor = NSColor.white.withAlphaComponent(0.75)
        hintView.isHidden = true
        glassView.addSubview(hintView)

        return (backdrop, hintView)
    }
    
    func subscribeTo(previewItem: BehaviorRelay<HistoryItem?>) -> Disposable {
        return previewItem
            .subscribe(onNext: { [weak self] item in
                guard let self = self else { return }
                self.previewItem = item
                if let item = item {
                    let screenFrame = State.getCurrentScreen(forMouseLocation: NSEvent.mouseLocation).frame
                    if let backdrop = self.backdropWindow {
                        backdrop.setFrame(screenFrame, display: true)
                        backdrop.orderFront(nil)
                    }
                    self.showWindow(nil)
                    self.updateController(forItem: item)
                    if let backdropNumber = self.backdropWindow?.windowNumber {
                        self.window?.order(.above, relativeTo: backdropNumber)
                    }
                    self.showZoomHintIfNeeded()
                    self.startMouseMonitors()
                }
                else {
                    self.hideZoomHint()
                    self.stopMouseMonitors()
                    self.backdropWindow?.orderOut(nil)
                    self.close()
                }
            })
    }

    private func showZoomHintIfNeeded() {
        zoomHintHideWorkItem?.cancel()
        guard (contentViewController as? PreviewViewController)?.zoomScrollView != nil,
              let backdrop = backdropWindow,
              let previewFrame = window?.frame,
              let hintView = zoomHintImageView else {
            hideZoomHint()
            return
        }
        let iconSize: CGFloat = 64
        let x = (previewFrame.midX - backdrop.frame.minX) - iconSize / 2
        let y = max(16, (previewFrame.minY - backdrop.frame.minY) - 16 - iconSize)
        hintView.frame = NSRect(x: x, y: y, width: iconSize, height: iconSize)
        hintView.alphaValue = 1.0
        hintView.isHidden = false

        let workItem = DispatchWorkItem { [weak self] in
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.35
                self?.zoomHintImageView?.animator().alphaValue = 0.0
            } completionHandler: { [weak self] in
                if self?.zoomHintHideWorkItem?.isCancelled == false {
                    self?.zoomHintImageView?.isHidden = true
                }
            }
        }
        zoomHintHideWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: workItem)
    }

    private func hideZoomHint() {
        zoomHintHideWorkItem?.cancel()
        zoomHintHideWorkItem = nil
        zoomHintImageView?.alphaValue = 0.0
        zoomHintImageView?.isHidden = true
    }
    
    private func startMouseMonitors() {
        if localMouseMonitor == nil {
            localMouseMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { event in
                State.main.previewHistoryItem.accept(nil)
                return nil
            }
        }
        if localInputMonitor == nil {
            localInputMonitor = NSEvent.addLocalMonitorForEvents(matching: [.scrollWheel, .magnify]) { [weak self] event in
                guard let self = self,
                      let scrollView = (self.contentViewController as? PreviewViewController)?.zoomScrollView,
                      let docView = scrollView.documentView else {
                    return event
                }
                let screenPoint = event.window?.convertPoint(toScreen: event.locationInWindow) ?? NSEvent.mouseLocation
                let windowPoint = scrollView.window?.convertPoint(fromScreen: screenPoint) ?? event.locationInWindow
                let docPoint = docView.convert(windowPoint, from: nil)

                if event.type == .magnify {
                    let nextMag = min(max(scrollView.magnification * (1.0 + event.magnification), scrollView.minMagnification), scrollView.maxMagnification)
                    scrollView.setMagnification(nextMag, centeredAt: docPoint)
                    return nil
                }

                if event.type == .scrollWheel, event.modifierFlags.contains(.command) {
                    let rawDelta = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY * 0.015 : event.scrollingDeltaY * 0.12
                    guard abs(rawDelta) > 0 else { return nil }
                    let nextMag = min(max(scrollView.magnification * exp(rawDelta), scrollView.minMagnification), scrollView.maxMagnification)
                    scrollView.setMagnification(nextMag, centeredAt: docPoint)
                    return nil
                }
                return event
            }
        }
        if globalMouseMonitor == nil {
            globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { _ in
                State.main.previewHistoryItem.accept(nil)
            }
        }
    }
    
    private func stopMouseMonitors() {
        if let local = localMouseMonitor {
            NSEvent.removeMonitor(local)
            localMouseMonitor = nil
        }
        if let input = localInputMonitor {
            NSEvent.removeMonitor(input)
            localInputMonitor = nil
        }
        if let global = globalMouseMonitor {
            NSEvent.removeMonitor(global)
            globalMouseMonitor = nil
        }
    }
    
    func updateController(forItem item: HistoryItem) {
        let controller = self.getViewController(forItem: item)
        self.contentViewController = controller
        window?.setFrame(controller.configureView(forItem: item), display: true)
    }
    
    func getViewController(forItem item: HistoryItem) -> PreviewViewController {
        if item.getFileUrl() != nil {
            return previewQLViewController
        }
        else if item.types.contains(.tiff) || item.types.contains(.png) {
            return previewImageViewController
        }
        else {
            return previewTextViewController
        }
    }
    
    func onShowsRichText(_ showsRichText: Bool) {
        if let item = previewItem {
            previewTextViewController.isRichText = showsRichText
            if getViewController(forItem: item) is PreviewTextViewController {
                updateController(forItem: item)
            }
        }
    }
}
