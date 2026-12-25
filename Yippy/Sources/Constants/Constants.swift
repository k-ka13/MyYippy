//
//  Constants.swift
//  Yippy
//
//  Created by Matthew Davidson on 7/8/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa

struct Constants {
    
    struct panel {
        static let menuWidth: CGFloat = 400
        static let maxCellHeight: CGFloat = 200
    }
    
    struct fonts {
        
        static var yippyPlainText: NSFont {
            if #available(OSX 10.15, *) {
                return NSFont(name: "SF Mono Regular", size: 12) ?? NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
//                return NSFont(name: "Roboto Mono Light for Powerline", size: 12) ?? NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
            }
            else {
                return NSFont(name: "Roboto Mono Light for Powerline", size: 12) ?? NSFont.systemFont(ofSize: 12)
            }
        }
        
        static var yippyFileNameText: NSFont {
            if #available(OSX 10.15, *) {
                return NSFont(name: "Roboto Mono Light for Powerline", size: 12) ?? NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
            }
            else {
                return NSFont(name: "Roboto Mono Light for Powerline", size: 12) ?? NSFont.systemFont(ofSize: 12)
            }
        }
    }
    
    struct urls {
        static var applicationSupport: URL {
            return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        }
        
        static var yippyAppSupport: URL {
            return applicationSupport.appendingPathComponent(Bundle.main.bundleIdentifier!, isDirectory: true)
        }
        
        static var history: URL {
            return yippyAppSupport.appendingPathComponent("history", isDirectory: true)
        }
        
        static var historyOrder: URL {
            return history.appendingPathComponent("order.xml", isDirectory: false)
        }
        
        static var pinned: URL {
            return yippyAppSupport.appendingPathComponent("pinned", isDirectory: true)
        }
        
        static var pinnedOrder: URL {
            return pinned.appendingPathComponent("order.xml", isDirectory: false)
        }
        
        static var errorLog: URL {
            return yippyAppSupport.appendingPathComponent("error.log", isDirectory: false)
        }
        
        static var warningLog: URL {
            return yippyAppSupport.appendingPathComponent("warning.log", isDirectory: false)
        }
    }
    
    struct logging {
        
        static let historyErrorDomain = "YippyHistoryErrorDomain"
        
        static let historyWarningDomain = "YippyHistoryWarningDomain"
    }
    
    struct system {
        
        static let maxHistoryItems = 5000
    }
    
    struct settings {
        
        static let maxHistoryItemsOptions = [50, 100, 200, 500, 750, 1000, 1500]
        
        static let maxHistoryItemsDefaultIndex = 3
        
        static let maxHistoryItemsDefault = Constants.settings.maxHistoryItemsOptions[Constants.settings.maxHistoryItemsDefaultIndex]
        
        static let fullViewSizeOptions = [50, 55, 60, 65, 70, 75, 80]
        
        static let fullViewSizeDefaultIndex = 0
    }
}
