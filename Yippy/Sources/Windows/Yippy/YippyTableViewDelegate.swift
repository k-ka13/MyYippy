//
//  YippyTableViewDelegate.swift
//  Yippy
//
//  Created by Matthew Davidson on 27/10/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Foundation

protocol YippyTableViewDelegate {
    
    func yippyTableView(_ yippyTableView: YippyTableView, selectedDidChange selected: IndexSet)
    
    func yippyTableView(_ yippyTableView: YippyTableView, copyItemAt index: Int)
    
    func yippyTableView(_ yippyTableView: YippyTableView, pasteAsPlainTextAt index: Int)
    
    func yippyTableView(_ yippyTableView: YippyTableView, pinItemsAt indexes: IndexSet)
    
    func yippyTableView(_ yippyTableView: YippyTableView, unpinItemsAt indexes: IndexSet)
    
    func yippyTableViewCanPin(_ yippyTableView: YippyTableView) -> Bool
    
    func yippyTableViewCanUnpin(_ yippyTableView: YippyTableView) -> Bool
    
    func yippyTableView(_ yippyTableView: YippyTableView, previewItemAt index: Int)
    
    func yippyTableView(_ yippyTableView: YippyTableView, deleteItemsAt indexes: IndexSet)
    
    func yippyTableView(_ yippyTableView: YippyTableView, didDoubleClickAt index: Int)
}
