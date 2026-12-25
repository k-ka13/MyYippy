//
//  YippyHistory.swift
//  Yippy
//
//  Created by Matthew Davidson on 4/10/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa

class YippyHistory {
    
    let history: History
    var items: [HistoryItem]
    
    let pasteboard: NSPasteboard
    
    init(history: History, items: [HistoryItem]) {
        self.history = history
        self.items = items
        self.pasteboard = NSPasteboard.general
    }
    
    private func copyToPasteboard(at index: Int) {
        guard index >= 0 && index < items.count else { return }
        // Internally action the pasteboard change
        // Our pasteboard monitor will detect the change
        // But our `History` will know that it has already been consumed
        history.moveItem(at: index, to: 0)
        let newChangeCount = pasteboard.clearContents()
        State.main.history.recordPasteboardChange(withCount: newChangeCount)
        
        // Write object
        pasteboard.writeObjects([items[index]])
    }
    
    func copy(selected: Int) {
        copyToPasteboard(at: selected)
    }
    
    func paste(selected: Int) {
        copyToPasteboard(at: selected)
        
        DispatchQueue.main.async {
            self.executePaste(startTime: Date())
        }
    }
    
    private func plainTextString(for item: HistoryItem) -> String? {
        if let str = item.getPlainString() {
            return str
        }
        if let rtfStr = item.getRtfAttributedString()?.string {
            return rtfStr
        }
        if let htmlStr = item.getHtmlAttributedString()?.string {
            return htmlStr
        }
        if let urlStr = item.getUrl()?.absoluteString {
            return urlStr
        }
        if let filePath = item.getFileUrl()?.path {
            return filePath
        }
        return nil
    }
    
    func pasteAsPlainText(selected: Int) {
        guard selected >= 0 && selected < items.count else { return }
        let item = items[selected]
        guard let plainText = plainTextString(for: item) else {
            paste(selected: selected)
            return
        }
        
        history.moveItem(at: selected, to: 0)
        let newChangeCount = pasteboard.clearContents()
        State.main.history.recordPasteboardChange(withCount: newChangeCount)
        pasteboard.writeObjects([plainText as NSString])
        State.main.history.recordPasteboardChange(withCount: pasteboard.changeCount)
        
        DispatchQueue.main.async {
            self.executePaste(startTime: Date())
        }
    }
    
    private func executePaste(startTime: Date) {
        if NSApp.isActive {
            if Date().timeIntervalSince(startTime) > 2 {
                return
            }
            DispatchQueue.main.asyncAfter(deadline: DispatchTime.now() + 0.03) {
                self.executePaste(startTime: startTime)
            }
        }
        else {
            Helper.pressCommandV()
        }
    }
    
    /// Returns the next items to select
    func delete(selected indexes: IndexSet) -> IndexSet {
        let validIndexes = indexes.filteredIndexSet { $0 >= 0 && $0 < items.count }
        guard !validIndexes.isEmpty else { return IndexSet() }
        
        history.deleteItems(at: validIndexes)
        if validIndexes.contains(0) {
            // If we want to remove this, then we may have to change the `HistoryItem` writingOptions() to not `.promised`, because if something is pasted from history, then deleted, it can no longer satisfy the promise.
            pasteboard.clearContents()
        }
        
        let remainingCount = items.count - validIndexes.count
        guard remainingCount > 0, let firstDeleted = validIndexes.first else {
            return IndexSet()
        }
        return IndexSet(integer: min(firstDeleted, remainingCount - 1))
    }
}

