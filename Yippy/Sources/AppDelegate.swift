//
//  AppDelegate.swift
//  Yippy
//
//  Created by Matthew Davidson on 26/7/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Cocoa
import RxSwift
import RxRelay
import RxCocoa

@NSApplicationMain
class AppDelegate: NSObject, NSApplicationDelegate {
    
    let disposeBag = DisposeBag()

    func applicationDidFinishLaunching(_ aNotification: Notification) {
        checkBuildFlags()
        checkLaunchArgs()
        Controller.main = Controller(state: State.main, settings: Settings.main)
        
        requestAccessibilityIfNeeded()

        setupHotKey()
    }

    func applicationWillTerminate(_ aNotification: Notification) {
        
    }
    
    func checkLaunchArgs() {
        if CommandLine.arguments.contains("--uitesting") {
            do {
                try UITesting.setupUITestEnvironment(launchArgs: CommandLine.arguments, environment: ProcessInfo.processInfo.environment)
            }
            catch {
                NSAlert(error: error).runModal()
            }
        }
    }
    
    func checkBuildFlags() {
        #if BETA
        YippyStatusItem.statusItemButtonImage = NSImage(named: NSImage.Name("YippyBetaStatusBarIcon"))
        #endif
    }
    
    func requestAccessibilityIfNeeded() {
        // Prompt for Accessibility access on launch if not already granted.
        _ = Helper.isControlGranted(showPopup: true)
    }
    
    func setupHotKey() {
        YippyHotKeys.toggle.changeHotKey(keyCombo: KeyCombo(key: .v, modifiers: [.option]))
        YippyHotKeys.toggle.onDown {
            Controller.main.togglePopover()
        }
    }
}
