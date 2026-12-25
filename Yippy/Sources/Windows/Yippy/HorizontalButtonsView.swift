//
//  HorizontalButtonsView.swift
//  Yippy
//
//  Created by Matthew Davidson on 30/10/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa
import RxSwift
import RxRelay

class HorizontalButtonsView: NSScrollView {
    
    private var buttons = [NSButton]()
    private var buttonsDocumentView = NSView(frame: .zero)
    private var selectedIndex: Int?
    
    var leftPadding: CGFloat = 20
    var rightPadding: CGFloat = 20
    var innerPadding: CGFloat = 10
    
    var yippyDelegate: HorizontalButtonsViewDelegate?
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        
        commonInit()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        
        commonInit()
    }
    
    private func commonInit() {
        horizontalScrollElasticity = .automatic
        verticalScrollElasticity = .none
    }
    
    func bind(toData data: Observable<[String]>) -> Disposable {
        return data.bind(onNext: {
            self.buttons = self.createButtons(data: $0)
            self.buttonsDocumentView = NSView()
            self.buttons.forEach({self.buttonsDocumentView.addSubview($0)})
            self.layoutButtons()
        })
    }
    
    func bind(toSelected selected: Observable<Int>) -> Disposable {
        return selected.bind(onNext: {
            self.updateSelected($0)
        })
    }
    
    private func createButtons(data: [String]) -> [NSButton] {
        return data.enumerated().map({
            let button = NSButton(title: $1, target: self, action: #selector(buttonHandler(_:)))
            button.isBordered = false
            button.wantsLayer = true
            button.layer?.cornerRadius = 6
            button.tag = $0
            button.state = .off
            button.sizeToFit()
            button.frame.size = NSSize(width: button.frame.width + 20, height: max(button.frame.height + 6, 24))
            applyButtonStyle(button, isSelected: false)
            return button
        })
    }
    
    private func getWidth(buttons: [NSButton]) -> CGFloat {
        guard !buttons.isEmpty else { return 0 }
        return buttons.reduce(0, {$0 + $1.frame.width}) + CGFloat(buttons.count - 1) * innerPadding
    }
    
    private func layoutButtons() {
        let buttonWidth = getWidth(buttons: buttons)
        let totalWidth = buttonWidth + leftPadding + rightPadding
        let documentViewWidth = totalWidth < contentView.frame.width ? contentView.frame.width : totalWidth
        self.buttonsDocumentView.frame = CGRect(x: 0, y: 0, width: documentViewWidth, height: contentView.frame.height)
        
        var x: CGFloat = leftPadding
        if totalWidth < contentView.frame.width {
            x = contentView.frame.midX - buttonWidth/2
        }
        
        for button in buttons {
            let y = floor((contentView.frame.height - button.frame.height) / 2)
            button.setFrameOrigin(NSPoint(x: x, y: max(0, y)))
            x += button.frame.width + innerPadding
        }
        
        self.documentView = buttonsDocumentView
    }
    
    private func updateSelected(_ selected: Int?) {
        selectedIndex = selected
        for (i, button) in buttons.enumerated() {
            let isSelected = i == selected
            button.state = isSelected ? .on : .off
            applyButtonStyle(button, isSelected: isSelected)
        }
    }
    
    private func applyButtonStyle(_ button: NSButton, isSelected: Bool) {
        let titleColor: NSColor = isSelected ? .white : .secondaryLabelColor
        let font = isSelected ? NSFont.systemFont(ofSize: 12, weight: .semibold) : NSFont.systemFont(ofSize: 12, weight: .regular)
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        button.attributedTitle = NSAttributedString(
            string: button.title,
            attributes: [
                .foregroundColor: titleColor,
                .font: font,
                .paragraphStyle: paragraphStyle
            ]
        )
        
        if isSelected {
            if #available(OSX 10.14, *) {
                button.layer?.backgroundColor = NSColor.controlAccentColor.cgColor
            } else {
                button.layer?.backgroundColor = NSColor.systemBlue.cgColor
            }
            button.layer?.borderWidth = 0
        } else {
            button.layer?.backgroundColor = NSColor.clear.cgColor
            button.layer?.borderWidth = 1
            button.layer?.borderColor = NSColor.systemGray.withAlphaComponent(0.35).cgColor
        }
    }
    
    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateSelected(selectedIndex)
    }
    
    @objc private func buttonHandler(_ sender: NSButton) {
        updateSelected(sender.tag)
        yippyDelegate?.horizontalButtonsView(self, didClickButtonAt: sender.tag)
    }
    
    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        
        layoutButtons()
    }
}

protocol HorizontalButtonsViewDelegate {
    
    func horizontalButtonsView(_ horizontalButtonsView: HorizontalButtonsView, didClickButtonAt i: Int)
    
}
