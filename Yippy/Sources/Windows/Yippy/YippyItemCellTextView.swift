//
//  YippyItemCellTextView.swift
//  Yippy
//
//  Created by Matthew Davidson on 11/10/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa

class YippyItemCellTextView: NSTextView {
    
    override func mouseDown(with event: NSEvent) {
        self.nextResponder?.mouseDown(with: event)
    }
    
    override func rightMouseDown(with event: NSEvent) {
        self.nextResponder?.rightMouseDown(with: event)
    }
    
    override func menu(for event: NSEvent) -> NSMenu? {
        return nil
    }
    
    var textInset: NSEdgeInsets = NSEdgeInsetsZero {
        didSet {
            textContainerInset = CGSize(width: (textInset.left + textInset.right)/2, height: (textInset.top + textInset.bottom)/2)
        }
    }
    
    var usingEdgeInsets = false
    
    override var textContainerOrigin: NSPoint {
        if usingEdgeInsets {
            return NSPoint(x: textInset.left, y: textInset.top)
        }
        else {
            return super.textContainerOrigin
        }
    }
    
    override var bounds: NSRect {
        get { super.bounds }
        set { super.bounds = NSRect(origin: .zero, size: newValue.size) }
    }
    
    override func setBoundsOrigin(_ newOrigin: NSPoint) {
        super.setBoundsOrigin(.zero)
    }
    
    override func scroll(_ point: NSPoint) {
    }
    
    override func scrollRangeToVisible(_ range: NSRange) {
    }
}
