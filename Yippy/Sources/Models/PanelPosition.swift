//
//  PanelPosition.swift
//  Yippy
//
//  Created by Matthew Davidson on 6/8/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa

enum PanelPosition: Int, Codable, CaseIterable {
    case right = 0
    case centerExtraSmall = 8
    case centerSmall = 4
    case nearCursor = 9
    
    public func getFrame(forScreen screen: NSScreen, cursorPoint: NSPoint? = nil, frontmostPID: pid_t? = nil) -> NSRect {
        let usable = Self.usableFrame(for: screen, frontmostPID: frontmostPID)
        switch self {
        case .right:
            return NSRect(x: usable.maxX - Constants.panel.menuWidth, y: usable.minY, width: Constants.panel.menuWidth, height: usable.height)
        case .centerExtraSmall:
            let size = NSSize(width: screen.frame.width / 3, height: screen.frame.height / 3)
            return Self.centerRect(ofSize: size, inRect: screen.frame)
        case .centerSmall:
            let size = NSSize(width: screen.frame.width / 2, height: screen.frame.height / 2)
            return Self.centerRect(ofSize: size, inRect: screen.frame)
        case .nearCursor:
            let size = NSSize(
                width: min((screen.frame.width / 3) * 0.9, usable.width),
                height: min(screen.frame.height / 3, usable.height)
            )
            guard let cursor = cursorPoint else {
                return Self.centerRect(ofSize: size, inRect: usable)
            }
            let leftCursorInset: CGFloat = 7
            let verticalInset: CGFloat = 18
            let maxX = max(usable.minX, usable.maxX - size.width)
            let maxY = max(usable.minY, usable.maxY - size.height)
            let x = min(max(cursor.x - leftCursorInset, usable.minX), maxX)
            let y = min(max(cursor.y - verticalInset, usable.minY), maxY)
            return NSRect(origin: NSPoint(x: x, y: y), size: size)
        }
    }

    private static func usableFrame(for screen: NSScreen, frontmostPID: pid_t?) -> NSRect {
        guard isFullScreenActive(on: screen, frontmostPID: frontmostPID) else {
            return screen.visibleFrame
        }
        let topInset = screen.safeAreaInsets.top
        return NSRect(
            x: screen.frame.minX,
            y: screen.frame.minY,
            width: screen.frame.width,
            height: max(0, screen.frame.height - topInset)
        )
    }

    private static func isFullScreenActive(on screen: NSScreen, frontmostPID: pid_t?) -> Bool {
        guard let primaryHeight = NSScreen.screens.first?.frame.height,
              let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return false
        }
        let selfPID = ProcessInfo.processInfo.processIdentifier
        let targetPID = (frontmostPID != nil && frontmostPID != selfPID) ? frontmostPID : nil
        let screenFrame = screen.frame
        let minTopY = screenFrame.maxY - screen.safeAreaInsets.top - 2

        for info in windowList {
            guard let layer = info[kCGWindowLayer as String] as? Int, layer == 0,
                  let ownerPID = info[kCGWindowOwnerPID as String] as? pid_t,
                  ownerPID != selfPID else {
                continue
            }
            if let targetPID = targetPID, ownerPID != targetPID {
                continue
            }
            guard let boundsDict = info[kCGWindowBounds as String] as? [String: Any],
                  let quartzBounds = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else {
                continue
            }
            let cocoaRect = NSRect(
                x: quartzBounds.origin.x,
                y: primaryHeight - quartzBounds.maxY,
                width: quartzBounds.width,
                height: quartzBounds.height
            )
            if abs(cocoaRect.minX - screenFrame.minX) <= 2,
               abs(cocoaRect.width - screenFrame.width) <= 2,
               cocoaRect.minY <= screenFrame.minY + 2,
               cocoaRect.maxY >= minTopY {
                return true
            }
        }
        return false
    }
    
    static func fullViewFrame(forScreen screen: NSScreen, percent: Int = State.main.fullViewSizePercent.value) -> NSRect {
        let clamped = max(10, min(percent, 100))
        let factor = CGFloat(clamped) / 100.0
        let size = NSSize(width: screen.frame.width * factor, height: screen.frame.height * factor)
        return centerRect(ofSize: size, inRect: screen.frame)
    }

    private static func centerRect(ofSize size: NSSize, inRect rect: NSRect) -> NSRect {
        return NSRect(origin: NSPoint(x: (rect.width - size.width) / 2 + rect.minX, y: (rect.height - size.height) / 2 + rect.minY), size: size)
    }
    
    var title: String {
        switch self {
        case .right:
            return "Right"
        case .centerExtraSmall:
            return "Center Small"
        case .centerSmall:
            return "Center Medium"
        case .nearCursor:
            return "Near Cursor"
        }
    }
    
    var identifier: String {
        switch self {
        case .right:
            return Accessibility.identifiers.positionRightButton
        case .centerExtraSmall:
            return Accessibility.identifiers.positionCenterExtraSmall
        case .centerSmall:
            return Accessibility.identifiers.positionCenterSmall
        case .nearCursor:
            return Accessibility.identifiers.positionNearCursorButton
        }
    }
}
