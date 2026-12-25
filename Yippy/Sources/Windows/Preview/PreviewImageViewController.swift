//
//  PreviewTiffViewController.swift
//  Yippy
//
//  Created by Matthew Davidson on 17/10/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa

class PreviewImageViewController: NSViewController, PreviewViewController {
    
    static let identifier = NSStoryboard.SceneIdentifier(stringLiteral: "PreviewImageViewController")
    
    var scrollView: NSScrollView!
    var imageView: NSImageView!
    
    var zoomScrollView: NSScrollView? {
        return scrollView
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        scrollView = NSScrollView(frame: .zero)
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.allowsMagnification = true
        scrollView.minMagnification = 1.0
        scrollView.maxMagnification = 8.0
        view.addSubview(scrollView)
        
        imageView = NSImageView(frame: .zero)
        imageView.translatesAutoresizingMaskIntoConstraints = true
        imageView.imageScaling = .scaleProportionallyDown
        imageView.imageAlignment = .alignCenter
        scrollView.documentView = imageView
        
        view.wantsLayer = true
        view.layer?.cornerRadius = 12
        view.layer?.masksToBounds = true
        view.layer?.borderWidth = 1.125
        let glassBorderColor = NSColor(calibratedWhite: 1.0, alpha: 0.22).cgColor
        (view as? YippyItemContentView)?.borderColorOverride = glassBorderColor
        view.layer?.borderColor = glassBorderColor
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    func configureView(forItem item: HistoryItem) -> NSRect {
        // TODO: Fix with "Missing image" image
        let image = item.getImage() ?? NSImage(size: NSSize(width: 0, height: 0))
        let frame = calculateWindowFrame(forImage: image)
        imageView.image = image
        scrollView.magnification = 1.0
        imageView.frame = NSRect(origin: .zero, size: frame.size)
        scrollView.contentView.scroll(to: .zero)
        scrollView.reflectScrolledClipView(scrollView.contentView)
        return frame
    }
    
    func calculateWindowFrame(forImage image: NSImage) -> NSRect {
        return PanelPosition.fullViewFrame(forScreen: State.main.currentScreen.value)
    }
}
