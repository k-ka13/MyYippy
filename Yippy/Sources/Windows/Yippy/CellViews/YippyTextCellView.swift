//
//  YippyTextCellView.swift
//  Yippy
//
//  Created by Matthew Davidson on 2/8/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Cocoa

class YippyTextCellView: YippyItemBaseCellView, YippyItem {
    
    // MARK: - UI Constants
    
    static let padding = NSEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
    static let colorPillSize = NSSize(width: 24, height: 16)
    static let colorPillSpacing: CGFloat = 8
    
    static let textInset = NSEdgeInsetsZero // NSEdgeInsets(top: 10, left: 20, bottom: 10, right: 20)
    
    private var colorPillView: NSView!
    private var textLeadingConstraint: NSLayoutConstraint!
    
    override class var identifier: NSUserInterfaceItemIdentifier {
        return NSUserInterfaceItemIdentifier(Accessibility.identifiers.yippyTextCellView)
    }
    
    // MARK: - Methods
    
    override func commonInit() {
        super.commonInit()
        
        setupItemTextView()
    }
    
    func setupItemTextView() {
        // Define the maximum size of the text container, so that the text renders correctly when there needs to be clipping.
        // Width can be any value
        itemTextView.textContainer?.size = NSSize(width: 300, height: Constants.panel.maxCellHeight - Self.padding.top - Self.padding.bottom - Self.textInset.yTotal - Self.contentViewInsets.yTotal)
        
        itemTextView.translatesAutoresizingMaskIntoConstraints = false
        itemTextView.isEditable = false
        itemTextView.isSelectable = false
        itemTextView.usingEdgeInsets = true
        itemTextView.textInset = Self.textInset
        itemTextView.textContainer?.lineFragmentPadding = 0
        itemTextView.textContainer?.widthTracksTextView = true
        itemTextView.textContainer?.heightTracksTextView = true
        itemTextView.isHorizontallyResizable = false
        itemTextView.isVerticallyResizable = false
        itemTextView.wantsLayer = true
        itemTextView.layer?.masksToBounds = true
        
        contentView.addSubview(itemTextView)
        
        colorPillView = NSView(frame: .zero)
        colorPillView.translatesAutoresizingMaskIntoConstraints = false
        colorPillView.wantsLayer = true
        colorPillView.layer?.cornerRadius = 4
        colorPillView.layer?.borderWidth = 0.75
        colorPillView.layer?.borderColor = NSColor.systemGray.withAlphaComponent(0.5).cgColor
        colorPillView.isHidden = true
        contentView.addSubview(colorPillView)
        
        // Add constraints for the color pill and item text view
        contentView.addConstraint(NSLayoutConstraint(item: colorPillView!, attribute: .leading, relatedBy: .equal, toItem: contentView, attribute: .leading, multiplier: 1, constant: Self.padding.left))
        colorPillView.centerYAnchor.constraint(equalTo: itemTextView.centerYAnchor).isActive = true
        colorPillView.widthAnchor.constraint(equalToConstant: Self.colorPillSize.width).isActive = true
        colorPillView.heightAnchor.constraint(equalToConstant: Self.colorPillSize.height).isActive = true
        
        textLeadingConstraint = NSLayoutConstraint(item: itemTextView!, attribute: .leading, relatedBy: .equal, toItem: contentView, attribute: .leading, multiplier: 1, constant: Self.padding.left)
        contentView.addConstraint(textLeadingConstraint)
        contentView.addConstraint(NSLayoutConstraint(item: itemTextView!, attribute: .top, relatedBy: .equal, toItem: contentView, attribute: .top, multiplier: 1, constant: Self.padding.top))
        contentView.addConstraint(NSLayoutConstraint(item: contentView!, attribute: .trailing, relatedBy: .equal, toItem: itemTextView, attribute: .trailing, multiplier: 1, constant: Self.padding.right))
        contentView.addConstraint(NSLayoutConstraint(item: contentView!, attribute: .bottom, relatedBy: .equal, toItem: itemTextView, attribute: .bottom, multiplier: 1, constant: Self.padding.bottom))
    }
    
    static let displayCharacterLimit = 2500
    
    func setupCell(withYippyTableView yippyTableView: YippyTableView, forHistoryItem historyItem: HistoryItem, at i: Int) {
        if let color = historyItem.getParsedColor() {
            colorPillView.layer?.backgroundColor = color.withAlphaComponent(1.0).cgColor
            colorPillView.isHidden = false
            textLeadingConstraint.constant = Self.padding.left + Self.colorPillSize.width + Self.colorPillSpacing
        } else {
            colorPillView.layer?.backgroundColor = nil
            colorPillView.isHidden = true
            textLeadingConstraint.constant = Self.padding.left
        }
        itemTextView.attributedText = HistoryItemText.getAttributedString(forItem: historyItem, usingItemRtf: yippyTableView.isRichText, maxLength: Self.displayCharacterLimit)
        
        setHighlight(isSelected: yippyTableView.isRowSelected(i))
    }
    
    static func getTextContainerWidth(cellWidth: CGFloat) -> CGFloat {
        return cellWidth - Self.padding.left - Self.padding.right - Self.textInset.xTotal - Self.contentViewInsets.xTotal
    }
    
    static func getTextContainerMaxHeight() -> CGFloat {
        return Constants.panel.maxCellHeight - Self.padding.top - Self.padding.bottom - Self.textInset.yTotal - Self.contentViewInsets.yTotal
    }
    
    static func getCellHeight(estTextHeight: CGFloat) -> CGFloat {
        // Get the max height of the text container
        let maxTextContainerHeight = getTextContainerMaxHeight()
        
        return min(estTextHeight, maxTextContainerHeight) + Self.padding.top + Self.padding.bottom + Self.textInset.yTotal + Self.contentViewInsets.yTotal
    }
    
    static func calculateCellHeight(yippyTableView: YippyTableView, historyItem: HistoryItem) -> CGFloat {
        // Calculate the width of the cell
        let cellWidth = floor(yippyTableView.cellWidth)
        
        // Calculate the width of the text container
        let width = YippyTextCellView.getTextContainerWidth(cellWidth: cellWidth)
        
        // Create an attributed string of the text
        let attrStr = HistoryItemText.getAttributedString(forItem: historyItem, usingItemRtf: yippyTableView.isRichText, maxLength: Self.displayCharacterLimit)
        
        // Determine the height of the text
        let estTextHeight = attrStr.calculateSize(withMaxWidth: width).height
        
        // Add the padding back to get the height of the cell
        let height = YippyTextCellView.getCellHeight(estTextHeight: estTextHeight)
        
        return ceil(height)
    }
    
    static func getItemHeight(withYippyTableView yippyTableView: YippyTableView, forHistoryItem historyItem: HistoryItem) -> CGFloat {
        
        return calculateCellHeight(yippyTableView: yippyTableView, historyItem: historyItem)
    }
    
    class func makeItem() -> YippyItem {
        return YippyTextCellView(frame: .zero)
    }
}
