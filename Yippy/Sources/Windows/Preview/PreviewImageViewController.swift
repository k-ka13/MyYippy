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
    
    var imageView: NSImageView!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        imageView = NSImageView(frame: .zero)
        view.addSubview(imageView)
        
        view.wantsLayer = true
        view.layer?.cornerRadius = 12
        view.layer?.masksToBounds = true
        view.layer?.borderWidth = 1.125
        let glassBorderColor = NSColor(calibratedWhite: 1.0, alpha: 0.22).cgColor
        (view as? YippyItemContentView)?.borderColorOverride = glassBorderColor
        view.layer?.borderColor = glassBorderColor
        
        imageView.translatesAutoresizingMaskIntoConstraints = false
        // See: https://stackoverflow.com/a/24323553
        imageView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        imageView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        view.addConstraint(NSLayoutConstraint(item: imageView!, attribute: .top, relatedBy: .equal, toItem: view, attribute: .top, multiplier: 1, constant: 0))
        view.addConstraint(NSLayoutConstraint(item: imageView!, attribute: .leading, relatedBy: .equal, toItem: view, attribute: .leading, multiplier: 1, constant: 0))
        view.addConstraint(NSLayoutConstraint(item: view, attribute: .trailing, relatedBy: .equal, toItem: imageView, attribute: .trailing, multiplier: 1, constant: 0))
        view.addConstraint(NSLayoutConstraint(item: view, attribute: .bottom, relatedBy: .equal, toItem: imageView, attribute: .bottom, multiplier: 1, constant: 0))
    }
    
    func configureView(forItem item: HistoryItem) -> NSRect {
        // TODO: Fix with "Missing image" image
        let image = item.getImage() ?? NSImage(size: NSSize(width: 0, height: 0))
        imageView.image = image
        return calculateWindowFrame(forImage: image)
    }
    
    func calculateWindowFrame(forImage image: NSImage) -> NSRect {
        let targetFrame = PanelPosition.centerSmall.getFrame(forScreen: State.main.currentScreen.value)
        let maxWindowWidth = targetFrame.width
        let maxWindowHeight = targetFrame.height
        
        guard image.size.width > 0 && image.size.height > 0 else {
            return targetFrame
        }
        
        let scale = min(maxWindowWidth / image.size.width, maxWindowHeight / image.size.height, 1.0)
        let windowWidth = image.size.width * scale
        let windowHeight = image.size.height * scale
        
        let center = NSPoint(x: targetFrame.midX - windowWidth / 2, y: targetFrame.midY - windowHeight / 2)
        
        return NSRect(origin: center, size: NSSize(width: windowWidth, height: windowHeight))
    }
}
