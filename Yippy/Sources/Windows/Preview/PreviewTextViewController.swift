//
//  PreviewTextViewController.swift
//  Yippy
//
//  Created by Matthew Davidson on 9/10/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa

class PreviewTextViewController: NSViewController, PreviewViewController {
    
    static let identifier = NSStoryboard.SceneIdentifier(stringLiteral: "PreviewTextViewController")
    
    @IBOutlet var textView: NSTextView!
    
    let padding = NSEdgeInsets(top: 2.5, left: 2.5, bottom: 2.5, right: 2.5)
    @IBOutlet var topPaddingConstraint: NSLayoutConstraint!
    @IBOutlet var bottomPaddingConstraint: NSLayoutConstraint!
    @IBOutlet var rightPaddingConstraint: NSLayoutConstraint!
    @IBOutlet var leftPaddingConstraint: NSLayoutConstraint!
    
    var isRichText: Bool = false
    
    var zoomScrollView: NSScrollView? {
        return textView?.enclosingScrollView
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupTextView()
        
        view.wantsLayer = true
        view.layer?.cornerRadius = 12
        view.layer?.masksToBounds = true
        view.layer?.borderWidth = 1.125
        let glassBorderColor = NSColor(calibratedWhite: 1.0, alpha: 0.22).cgColor
        (view as? YippyItemContentView)?.borderColorOverride = glassBorderColor
        view.layer?.borderColor = glassBorderColor
        
        topPaddingConstraint.constant = padding.top
        bottomPaddingConstraint.constant = padding.bottom
        rightPaddingConstraint.constant = padding.right
        leftPaddingConstraint.constant = padding.left
    }
    
    func setupTextView() {
        textView.textContainerInset = NSSize(width: 15, height: 15)
        textView.textContainer?.lineFragmentPadding = 0
        textView.drawsBackground = false
        textView.isSelectable = true
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = true
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.autoresizingMask = []
        textView.textContainer?.widthTracksTextView = false
        textView.textContainer?.heightTracksTextView = false
        textView.textContainer?.containerSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        
        if let scrollView = textView.enclosingScrollView {
            scrollView.hasVerticalScroller = true
            scrollView.hasHorizontalScroller = true
            scrollView.autohidesScrollers = true
            scrollView.allowsMagnification = true
            scrollView.minMagnification = 0.5
            scrollView.maxMagnification = 5.0
        }
    }
    
    func configureView(forItem item: HistoryItem) -> NSRect {
        let text: NSAttributedString
        if isRichText, item.getRtfAttributedString() != nil {
            text = HistoryItemText.getAttributedString(forItem: item, usingItemRtf: true)
        } else {
            let font = NSFont(name: "SF Mono Regular", size: 14) ?? NSFont.monospacedSystemFont(ofSize: 14, weight: .regular)
            text = NSAttributedString(string: HistoryItemText.getString(forItem: item), attributes: [
                .font: font,
                .foregroundColor: NSColor.labelColor
            ])
        }
        let frame = PanelPosition.fullViewFrame(forScreen: State.main.currentScreen.value)
        
        let minWidth = max(100, frame.width - padding.xTotal)
        let minHeight = max(100, frame.height - padding.yTotal)
        textView.minSize = NSSize(width: minWidth, height: minHeight)
        textView.frame = NSRect(origin: .zero, size: textView.minSize)
        textView.attributedText = text
        textView.sizeToFit()
        
        if let scrollView = textView.enclosingScrollView {
            scrollView.magnification = 1.0
            scrollView.contentView.scroll(to: .zero)
            scrollView.reflectScrolledClipView(scrollView.contentView)
        }
        
        return frame
    }
}
