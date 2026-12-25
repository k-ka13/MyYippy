//
//  HistoryItemText.swift
//  Yippy
//
//  Created by Matthew Davidson on 12/4/20.
//  Copyright © 2020 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa

struct HistoryItemText {
    
    static let itemStringAttributes: [NSAttributedString.Key: Any] = [
        .font: Constants.fonts.yippyPlainText,
        .foregroundColor: NSColor.labelColor
    ]
    
    static func getString(forItem item: HistoryItem) -> String {
        if let plainStr = item.getPlainString() {
            return plainStr
        }
        else if let attrStr = item.getRtfAttributedString() {
            return attrStr.string
        }
        else if let htmlStr = item.getHtmlRawString() {
            return htmlStr
        }
        else if let url = item.getFileUrl() {
            return url.path
        }
        else {
            return "Unknown format"
        }
    }
    
    static func getAttributedString(forItem item: HistoryItem, usingItemRtf: Bool = true, maxLength: Int? = nil) -> NSAttributedString {
        if usingItemRtf, let attrStr = item.getRtfAttributedString() {
            if let maxLength = maxLength, attrStr.length > maxLength {
                let safeRange = (attrStr.string as NSString).rangeOfComposedCharacterSequences(for: NSRange(location: 0, length: maxLength))
                return attrStr.attributedSubstring(from: safeRange)
            }
            return attrStr
        }
        
        let text = getString(forItem: item)
        if let maxLength = maxLength, text.count > maxLength {
            return NSAttributedString(string: String(text.prefix(maxLength)), attributes: itemStringAttributes)
        }
        return NSAttributedString(string: text, attributes: itemStringAttributes)
    }
}
