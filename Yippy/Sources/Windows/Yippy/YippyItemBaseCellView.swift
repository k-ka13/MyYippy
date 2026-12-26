//
//  YippyItemBaseCellView.swift
//  Yippy
//
//  Created by Matthew Davidson on 13/10/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa

/// Abstract base class for all Yippy collection view items.
///
/// Creates and sets up the `contentView` and the `itemTextView`.
///
/// Handles highlight changes.
class YippyItemBaseCellView: NSTableCellView {
    
    static let contentViewInsets = NSEdgeInsets(top: 2.5, left: 2.5, bottom: 2.5, right: 2.5)
    
    class var identifier: NSUserInterfaceItemIdentifier {
        NSUserInterfaceItemIdentifier("YippyItemBaseCellView")
    }
    
    var contentView: YippyItemContentView!
    var itemTextView: YippyItemCellTextView!
    
    private var lastSetSelected: Bool?

    private static let selectedBorderColor = NSColor(calibratedRed: 10.0 / 255.0, green: 132.0 / 255.0, blue: 1.0, alpha: 1.0).cgColor
    
    override func updateLayer() {
        super.updateLayer()
        
        guard let lastSetSelected = self.lastSetSelected else { return }
        if !lastSetSelected { return }
        layer?.backgroundColor = Self.selectedBorderColor
    }
    
    func setHighlight(isSelected: Bool) {
        layer?.backgroundColor = isSelected ? Self.selectedBorderColor : NSColor.clear.cgColor
        contentView.layer?.borderWidth = isSelected ? 0 : 1
        self.lastSetSelected = isSelected
    }
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        
        commonInit()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        
        commonInit()
    }
    
    func commonInit() {
        contentView = YippyItemContentView(frame: .zero)
        addSubview(contentView)
        
        itemTextView = YippyItemCellTextView(usingTextLayoutManager: false)
        itemTextView.frame = .zero
        itemTextView.layoutManager?.allowsNonContiguousLayout = false
        contentView.addSubview(itemTextView)
        
        wantsLayer = true
        layer?.cornerRadius = 8.5
        itemTextView.drawsBackground = false
        itemTextView.setAccessibilityIdentifier(Accessibility.identifiers.yippyItemTextView)
        
        setupContentView()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        itemTextView.setBoundsOrigin(.zero)
    }
    
    func setupContentView() {
        contentView.translatesAutoresizingMaskIntoConstraints = false
        contentView.wantsLayer = true
        contentView.layer?.cornerRadius = 7
        contentView.layer?.borderWidth = 1
        contentView.layer?.masksToBounds = true
        
        addConstraint(NSLayoutConstraint(item: contentView!, attribute: .leading, relatedBy: .equal, toItem: self, attribute: .leading, multiplier: 1, constant: Self.contentViewInsets.left))
        addConstraint(NSLayoutConstraint(item: contentView!, attribute: .top, relatedBy: .equal, toItem: self, attribute: .top, multiplier: 1, constant: Self.contentViewInsets.top))
        addConstraint(NSLayoutConstraint(item: self, attribute: .trailing, relatedBy: .equal, toItem: contentView, attribute: .trailing, multiplier: 1, constant: Self.contentViewInsets.right))
        addConstraint(NSLayoutConstraint(item: self, attribute: .bottom, relatedBy: .equal, toItem: contentView, attribute: .bottom, multiplier: 1, constant: Self.contentViewInsets.bottom))
    }
    
    private var enclosingYippyTableView: YippyTableView? {
        var view: NSView? = superview
        while let current = view {
            if let tableView = current as? YippyTableView {
                return tableView
            }
            view = current.superview
        }
        return nil
    }
    
    override func rightMouseDown(with event: NSEvent) {
        guard let tableView = enclosingYippyTableView else { return }
        let row = tableView.row(for: self)
        guard row >= 0 else { return }
        
        let isBatch = tableView.selectedRowIndexes.contains(row) && tableView.selectedRowIndexes.count > 1
        if isBatch {
            let count = tableView.selectedRowIndexes.count
            let menu = NSMenu(title: "")
            
            if tableView.yippyDelegate?.yippyTableViewCanPin(tableView) == true {
                let pinItem = NSMenuItem(title: "Pin items (\(count))", action: #selector(pinItemClicked(_:)), keyEquivalent: "")
                pinItem.target = self
                _ = menu.with(menuItem: pinItem)
            } else if tableView.yippyDelegate?.yippyTableViewCanUnpin(tableView) == true {
                let unpinItem = NSMenuItem(title: "Unpin items (\(count))", action: #selector(unpinItemClicked(_:)), keyEquivalent: "")
                unpinItem.target = self
                _ = menu.with(menuItem: unpinItem)
            }
            
            let deleteItem = NSMenuItem(title: "Delete items (\(count))", action: #selector(deleteItemClicked(_:)), keyEquivalent: "")
            deleteItem.target = self
            _ = menu.with(menuItem: deleteItem)
            
            NSMenu.popUpContextMenu(menu, with: event, for: self)
            return
        }
        
        let fullViewItem = NSMenuItem(title: "Full view", action: #selector(fullViewItemClicked(_:)), keyEquivalent: "")
        fullViewItem.target = self
        
        let copyItem = NSMenuItem(title: "Copy item", action: #selector(copyItemClicked(_:)), keyEquivalent: "")
        copyItem.target = self
        
        let deleteItem = NSMenuItem(title: "Delete item", action: #selector(deleteItemClicked(_:)), keyEquivalent: "")
        deleteItem.target = self
        
        let menu = NSMenu(title: "")
            .with(menuItem: fullViewItem)
            .with(menuItem: copyItem)
        
        if self is YippyTextCellView {
            let pastePlainTextItem = NSMenuItem(title: "Paste without rich", action: #selector(pasteAsPlainTextClicked(_:)), keyEquivalent: "")
            pastePlainTextItem.target = self
            _ = menu.with(menuItem: pastePlainTextItem)
        }
        
        if tableView.yippyDelegate?.yippyTableViewCanPin(tableView) == true {
            let pinItem = NSMenuItem(title: "Pin item", action: #selector(pinItemClicked(_:)), keyEquivalent: "")
            pinItem.target = self
            _ = menu.with(menuItem: pinItem)
        } else if tableView.yippyDelegate?.yippyTableViewCanUnpin(tableView) == true {
            let unpinItem = NSMenuItem(title: "Unpin item", action: #selector(unpinItemClicked(_:)), keyEquivalent: "")
            unpinItem.target = self
            _ = menu.with(menuItem: unpinItem)
        }
        
        _ = menu.with(menuItem: deleteItem)
        
        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }
    
    @objc private func copyItemClicked(_ sender: NSMenuItem) {
        guard let tableView = enclosingYippyTableView else { return }
        let row = tableView.row(for: self)
        guard row >= 0 else { return }
        tableView.yippyDelegate?.yippyTableView(tableView, copyItemAt: row)
    }
    
    @objc private func pasteAsPlainTextClicked(_ sender: NSMenuItem) {
        guard let tableView = enclosingYippyTableView else { return }
        let row = tableView.row(for: self)
        guard row >= 0 else { return }
        tableView.yippyDelegate?.yippyTableView(tableView, pasteAsPlainTextAt: row)
    }
    
    @objc private func pinItemClicked(_ sender: NSMenuItem) {
        guard let tableView = enclosingYippyTableView else { return }
        let row = tableView.row(for: self)
        guard row >= 0 else { return }
        if tableView.selectedRowIndexes.contains(row) && tableView.selectedRowIndexes.count > 1 {
            tableView.yippyDelegate?.yippyTableView(tableView, pinItemsAt: tableView.selectedRowIndexes)
        } else {
            tableView.yippyDelegate?.yippyTableView(tableView, pinItemsAt: IndexSet(integer: row))
        }
    }
    
    @objc private func unpinItemClicked(_ sender: NSMenuItem) {
        guard let tableView = enclosingYippyTableView else { return }
        let row = tableView.row(for: self)
        guard row >= 0 else { return }
        if tableView.selectedRowIndexes.contains(row) && tableView.selectedRowIndexes.count > 1 {
            tableView.yippyDelegate?.yippyTableView(tableView, unpinItemsAt: tableView.selectedRowIndexes)
        } else {
            tableView.yippyDelegate?.yippyTableView(tableView, unpinItemsAt: IndexSet(integer: row))
        }
    }
    
    @objc private func fullViewItemClicked(_ sender: NSMenuItem) {
        guard let tableView = enclosingYippyTableView else { return }
        let row = tableView.row(for: self)
        guard row >= 0 else { return }
        tableView.yippyDelegate?.yippyTableView(tableView, previewItemAt: row)
    }
    
    @objc private func deleteItemClicked(_ sender: NSMenuItem) {
        guard let tableView = enclosingYippyTableView else { return }
        let row = tableView.row(for: self)
        guard row >= 0 else { return }
        if tableView.selectedRowIndexes.contains(row) && tableView.selectedRowIndexes.count > 1 {
            tableView.yippyDelegate?.yippyTableView(tableView, deleteItemsAt: tableView.selectedRowIndexes)
        } else {
            tableView.yippyDelegate?.yippyTableView(tableView, deleteItemsAt: IndexSet(integer: row))
        }
    }
}
