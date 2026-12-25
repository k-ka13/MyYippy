//
//  YippyItemContentView.swift
//  Yippy
//
//  Created by Matthew Davidson on 13/10/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa

/// A basic `NSView` subclass that handles updates of the system appearance (e.g. dark/light modes) and updates its `layer`'s background and border colors.
class YippyItemContentView: NSView {
    
    var customBackgroundColor: CGColor? {
        didSet {
            updateLayer()
        }
    }
    var borderColorOverride: CGColor?
    
    override func updateLayer() {
        super.updateLayer()
        
        layer?.backgroundColor = customBackgroundColor ?? NSColor(named: NSColor.Name("TextBackgroundColor"))?.cgColor
        layer?.borderColor = borderColorOverride ?? NSColor.systemGray.withAlphaComponent(0.55).cgColor
    }
}
