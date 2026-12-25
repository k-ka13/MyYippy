//
//  YippyWindowController.swift
//  Yippy
//
//  Created by Matthew Davidson on 25/9/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa
import Quartz
import RxSwift
import RxRelay

class YippyWindowController: NSWindowController {
    
    override func windowDidLoad() {
        super.windowDidLoad()
        
        window?.level = NSWindow.Level(NSWindow.Level.mainMenu.rawValue - 2)
        window?.isOpaque = false
        window?.backgroundColor = .clear
        window?.setAccessibilityIdentifier(Accessibility.identifiers.yippyWindow)
        window?.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleWindowResign(_:)),
            name: NSApplication.didResignActiveNotification,
            object: NSApp
        )
        if let window = window {
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(handleWindowResign(_:)),
                name: NSWindow.didResignKeyNotification,
                object: window
            )
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    static func createYippyWindowController() -> YippyWindowController {
        let storyboard = NSStoryboard(name: NSStoryboard.Name("Main"), bundle: nil)
        let identifier = NSStoryboard.SceneIdentifier(stringLiteral: "YippyWindowController")
        guard let windowController = storyboard.instantiateController(withIdentifier: identifier) as? YippyWindowController else {
            fatalError("Failed to load YippyWindowController of type YippyWindowController from the Main storyboard.")
        }
        
        return windowController
    }
    
    private var oldApp: NSRunningApplication?
    private var lastCursorPoint: NSPoint?
    
    func subscribeTo(toggle: BehaviorRelay<Bool>) -> Disposable {
        return toggle
            .distinctUntilChanged()
            .subscribe(onNext: { [weak self] isShown in
                guard let self = self else { return }
                if !isShown {
                    self.lastCursorPoint = nil
                    let isPreviewPanelKey = QLPreviewPanel.sharedPreviewPanelExists() && QLPreviewPanel.shared().isKeyWindow
                    let shouldRestoreOldApp = NSApp.isActive && (self.window?.isKeyWindow == true || isPreviewPanelKey)
                    self.close()
                    if shouldRestoreOldApp {
                        self.oldApp?.activate(options: .activateIgnoringOtherApps)
                    }
                }
                else {
                    self.oldApp = NSWorkspace.shared.frontmostApplication
                    let position = State.main.panelPosition.value
                    let frontPID = self.oldApp?.processIdentifier
                    let cursor = NSEvent.mouseLocation
                    let targetScreen = State.getCurrentScreen(forMouseLocation: cursor)
                    if position == .nearCursor {
                        self.lastCursorPoint = cursor
                        self.window?.setFrame(position.getFrame(forScreen: targetScreen, cursorPoint: cursor, frontmostPID: frontPID), display: true)
                    }
                    else {
                        self.lastCursorPoint = nil
                        self.window?.setFrame(position.getFrame(forScreen: targetScreen, frontmostPID: frontPID), display: true)
                    }
                    self.showWindow(nil)
                    self.window?.makeKey()
                    NSApp.activate(ignoringOtherApps: true)
                }
            })
    }
    
    @objc private func handleWindowResign(_ notification: Notification) {
        guard State.main.isHistoryPanelShown.value else { return }
        if notification.name == NSWindow.didResignKeyNotification,
           NSApp.isActive,
           QLPreviewPanel.sharedPreviewPanelExists(),
           QLPreviewPanel.shared().isVisible {
            return
        }
        State.main.isHistoryPanelShown.accept(false)
    }
    
    func subscribeFrameTo(position: Observable<PanelPosition>, screen: Observable<NSScreen>) -> Disposable {
        Observable.combineLatest(position, screen).subscribe(onNext: { [weak self] (position, screen) in
            let cursorPoint = position == .nearCursor ? (self?.lastCursorPoint ?? NSEvent.mouseLocation) : nil
            self?.window?.setFrame(position.getFrame(forScreen: screen, cursorPoint: cursorPoint, frontmostPID: self?.oldApp?.processIdentifier), display: true)
        })
    }
}
