//
//  YippyTableView.swift
//  Yippy
//
//  Created by Matthew Davidson on 2/10/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa

class YippyTableView: NSTableView {
    
    var yippyItems = [HistoryItem]()
    
    var yippyDelegate: YippyTableViewDelegate?
    
    var cellWidth: CGFloat {
        return tableColumns[0].width
    }
    
    var cellHeightsCache = CellHeightsCache()
    
    var isRichText: Bool = true
    
    private var isUpdatingSelection = false
    private var selectionAnchorRow: Int?
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        
        commonInit()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        
        commonInit()
    }
    
    private func commonInit() {
        selectionHighlightStyle = .none
        allowsMultipleSelection = true
        allowsColumnSelection = false
        
        intercellSpacing = NSSize(width: 40, height: 5)
        setAccessibilityIdentifier(Accessibility.identifiers.yippyTableView)
        
        delegate = self
        dataSource = self
        target = self
        doubleAction = #selector(handleDoubleClick)
    }
    
    @objc private func handleDoubleClick() {
        let row = clickedRow
        guard row >= 0 && row < yippyItems.count else { return }
        yippyDelegate?.yippyTableView(self, didDoubleClickAt: row)
    }
    
    override func mouseDown(with event: NSEvent) {
        guard let window = self.window else {
            super.mouseDown(with: event)
            return
        }
        
        let startPoint = convert(event.locationInWindow, from: nil)
        let row = self.row(at: startPoint)
        guard row >= 0 && row < yippyItems.count else {
            super.mouseDown(with: event)
            return
        }
        
        let flags = event.modifierFlags
        if flags.contains(.control) || flags.contains(.command) {
            var updated = selectedRowIndexes
            if updated.contains(row) {
                updated.remove(row)
            } else {
                updated.insert(row)
            }
            if updated.count == 1 {
                selectionAnchorRow = updated.first
            } else if updated.isEmpty {
                selectionAnchorRow = nil
            }
            selectItems(updated)
            yippyDelegate?.yippyTableView(self, selectedDidChange: selectedRowIndexes)
            return
        }
        
        if flags.contains(.shift) {
            let anchor = selectionAnchorRow ?? selectedRowIndexes.first ?? row
            selectionAnchorRow = anchor
            let range = min(anchor, row)...max(anchor, row)
            let updated = IndexSet(integersIn: range)
            selectItems(updated)
            yippyDelegate?.yippyTableView(self, selectedDidChange: selectedRowIndexes)
            return
        }
        
        if event.clickCount >= 2 {
            selectionAnchorRow = row
            let updated = IndexSet(integer: row)
            selectItems(updated)
            yippyDelegate?.yippyTableView(self, selectedDidChange: selectedRowIndexes)
            yippyDelegate?.yippyTableView(self, didDoubleClickAt: row)
            return
        }
        
        selectionAnchorRow = row
        let updated = IndexSet(integer: row)
        selectItems(updated)
        yippyDelegate?.yippyTableView(self, selectedDidChange: selectedRowIndexes)
        
        let startInWindow = event.locationInWindow
        while let nextEvent = window.nextEvent(matching: [.leftMouseDragged, .leftMouseUp], until: .distantFuture, inMode: .eventTracking, dequeue: true) {
            if nextEvent.type == .leftMouseUp {
                return
            }
            let dx = nextEvent.locationInWindow.x - startInWindow.x
            let dy = nextEvent.locationInWindow.y - startInWindow.y
            if hypot(dx, dy) > 5.0 {
                super.mouseDown(with: event)
                return
            }
        }
    }
    
    var selected: Int? {
        return self.selectedRowIndexes.first
    }
    
    func selectItems(_ indexes: IndexSet, scrollToRow: Int? = nil) {
        let oldSelection = selectedRowIndexes
        if indexes.isEmpty {
            selectionAnchorRow = nil
        } else if indexes.count == 1 {
            selectionAnchorRow = indexes.first
        }
        isUpdatingSelection = true
        selectRowIndexes(indexes, byExtendingSelection: false)
        isUpdatingSelection = false
        let changed = oldSelection.symmetricDifference(selectedRowIndexes)
        if !changed.isEmpty {
            updateSelectionHighlights(forRows: changed)
        }
        if let row = scrollToRow, row >= 0 && row < yippyItems.count {
            scrollRowToVisible(row)
        }
    }
    
    func updateSelectionHighlights(forRows rows: IndexSet) {
        for row in rows {
            if let cell = view(atColumn: 0, row: row, makeIfNecessary: false) as? YippyItemBaseCellView {
                cell.setHighlight(isSelected: isRowSelected(row))
            }
        }
    }
    
    func deselectItem(_ i: Int) {
        deselectRow(i)
    }
    
    func reloadItem(_ i: Int) {
        reloadData(forRowIndexes: IndexSet(arrayLiteral: i), columnIndexes: IndexSet(arrayLiteral: 0))
    }
    
    func redisplayVisible(yippyItems: [HistoryItem]) {
        let vis = visibleRect
        let range = rows(in: vis)
        for row in range.location..<range.location+range.length {
            guard let cell = view(atColumn: 0, row: row, makeIfNecessary: false) as? YippyItem else { continue }
            cell.setupCell(withYippyTableView: self, forHistoryItem: yippyItems[row], at: row)
        }
    }
    
    func reloadData(_ data: [HistoryItem], isRichText: Bool) {
        yippyItems = data
        self.isRichText = isRichText
        reloadData()
    }
}

extension YippyTableView: NSTableViewDataSource {
    
    func numberOfRows(in tableView: NSTableView) -> Int {
        return yippyItems.count
    }
    
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        
        let historyItem = yippyItems[row]
        let itemType = historyItem.getTableViewItemType()
        let cell = tableView.makeView(withIdentifier: itemType.identifier, owner: nil) as? YippyItem ?? itemType.makeItem()
        cell.setupCell(withYippyTableView: self, forHistoryItem: historyItem, at: row)
        if let cell = cell as? NSTableCellView {
            cell.setAccessibilityLabel(itemType.identifier.rawValue)
            cell.identifier = itemType.identifier
        }
        return cell as? NSView
    }
    
    func tableViewSelectionIsChanging(_ notification: Notification) {
        guard !isUpdatingSelection else { return }
        if let delegate = yippyDelegate {
            delegate.yippyTableView(self, selectedDidChange: selectedRowIndexes)
        }
    }
    
    func tableViewSelectionDidChange(_ notification: Notification) {
        guard !isUpdatingSelection else { return }
        if let delegate = yippyDelegate {
            delegate.yippyTableView(self, selectedDidChange: selectedRowIndexes)
        }
    }
    
    func tableViewColumnDidResize(_ notification: Notification) {
        NSAnimationContext.beginGrouping()
        NSAnimationContext.current.duration = 0
        noteHeightOfRows(withIndexesChanged: IndexSet(integersIn: 0..<yippyItems.count))
        NSAnimationContext.endGrouping()
        redisplayVisible(yippyItems: yippyItems)
    }
    
    func tableView(_ tableView: NSTableView, pasteboardWriterForRow row: Int) -> NSPasteboardWriting? {
        return yippyItems[row]
    }
    
    override func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        if context == .outsideApplication {
            return NSDragOperation.copy
        }
        else {
            return []
        }
    }
}

extension YippyTableView: NSTableViewDelegate {
    
    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        let historyItem = yippyItems[row]
        let itemType = historyItem.getTableViewItemType()
        
        if let height = cellHeightsCache.cellHeight(forId: historyItem.fsId, withCellIdentifier: itemType.identifier.rawValue, cellWidth: cellWidth, isRichText: isRichText) {
            return height
        }
        
        let height = historyItem.getTableViewItemType().getItemHeight(withYippyTableView: tableView as! YippyTableView, forHistoryItem: historyItem)
        
        cellHeightsCache.storeCellHeight(height, forId: historyItem.fsId, withCellIdentifier: itemType.identifier.rawValue, cellWidth: cellWidth, isRichText: isRichText)
        
        return height
    }
}
