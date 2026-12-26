//
//  YippyViewController.swift
//  Yippy
//
//  Created by Matthew Davidson on 26/7/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Cocoa
import RxSwift
import RxRelay
import RxCocoa

enum HistoryTab: Int {
    case general = 0
    case pinned = 1
}

class YippyViewController: NSViewController {
    
    @IBOutlet var yippyHistoryView: YippyTableView!
    
    @IBOutlet var itemGroupScrollView: HorizontalButtonsView!
    
    var yippyHistory = YippyHistory(history: State.main.history, items: [])
    
    let disposeBag = DisposeBag()
    
    var itemGroups = BehaviorRelay<[String]>(value: ["General", "Pinned"])
    
    let currentTab = BehaviorRelay<HistoryTab>(value: .general)
    
    var isRichText = Settings.main.showsRichText
    
    let results = BehaviorRelay<[HistoryItem]>(value: [])
    let selectedIndexes = BehaviorRelay<IndexSet>(value: IndexSet())
    private var selectionAnchor: Int?
    private var selectionLead: Int?
    private var pendingScrollRow: Int?
    
    private var activeHistory: History {
        return currentTab.value == .general ? State.main.history : State.main.pinnedHistory
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupGlassBackground()
        
        yippyHistoryView.yippyDelegate = self
        if let scrollView = yippyHistoryView.enclosingScrollView {
            scrollView.drawsBackground = false
            scrollView.scrollerStyle = .overlay
            scrollView.verticalScroller = TransparentSlotScroller()
        }
        itemGroupScrollView.yippyDelegate = self
        
        State.main.history.subscribe(onNext: onGeneralHistoryChange)
        State.main.pinnedHistory.subscribe(onNext: onPinnedHistoryChange)
        
        State.main.showsRichText.distinctUntilChanged().subscribe(onNext: onShowsRichText).disposed(by: disposeBag)
        
        State.main.isHistoryPanelShown
            .distinctUntilChanged()
            .filter { !$0 }
            .subscribe(onNext: { [weak self] _ in
                State.main.previewHistoryItem.accept(nil)
                self?.resetSelected()
            })
            .disposed(by: disposeBag)
        
        itemGroupScrollView.bind(toData: itemGroups.asObservable()).disposed(by: disposeBag)
        itemGroupScrollView.bind(toSelected: currentTab.map { $0.rawValue }).disposed(by: disposeBag)
        
        Observable.combineLatest(
            results,
            selectedIndexes.distinctUntilChanged().withPrevious(startWith: IndexSet())
        )
            .observeOn(MainScheduler.instance)
            .subscribe(onNext: onAllChange)
            .disposed(by: disposeBag)
        
        // TODO: Fix hack to make onAllChange run initially
        selectedIndexes.accept(IndexSet(integer: 1))
        resetSelected()
        
        YippyHotKeys.downArrow.onDown(goToNextItem)
        YippyHotKeys.downArrow.onLong(goToNextItem)
        YippyHotKeys.pageDown.onDown(goToNextItem)
        YippyHotKeys.pageDown.onLong(goToNextItem)
        YippyHotKeys.upArrow.onDown(goToPreviousItem)
        YippyHotKeys.upArrow.onLong(goToPreviousItem)
        YippyHotKeys.pageUp.onDown(goToPreviousItem)
        YippyHotKeys.pageUp.onLong(goToPreviousItem)
        YippyHotKeys.shiftDownArrow.onDown(extendSelectionDown)
        YippyHotKeys.shiftDownArrow.onLong(extendSelectionDown)
        YippyHotKeys.shiftUpArrow.onDown(extendSelectionUp)
        YippyHotKeys.shiftUpArrow.onLong(extendSelectionUp)
        YippyHotKeys.escape.onDown(close)
        YippyHotKeys.return.onDown(pasteSelected)
        
        bindHotKeyToYippyWindow(YippyHotKeys.downArrow, disposeBag: disposeBag)
        bindHotKeyToYippyWindow(YippyHotKeys.upArrow, disposeBag: disposeBag)
        bindHotKeyToYippyWindow(YippyHotKeys.shiftDownArrow, disposeBag: disposeBag)
        bindHotKeyToYippyWindow(YippyHotKeys.shiftUpArrow, disposeBag: disposeBag)
        bindHotKeyToYippyWindow(YippyHotKeys.return, disposeBag: disposeBag)
        bindHotKeyToYippyWindow(YippyHotKeys.escape, disposeBag: disposeBag)
        bindHotKeyToYippyWindow(YippyHotKeys.pageDown, disposeBag: disposeBag)
        bindHotKeyToYippyWindow(YippyHotKeys.pageUp, disposeBag: disposeBag)
    }
    
    private func setupGlassBackground() {
        let glassView = NSVisualEffectView(frame: view.bounds)
        glassView.autoresizingMask = [.width, .height]
        glassView.blendingMode = .behindWindow
        glassView.material = .hudWindow
        glassView.state = .active
        glassView.alphaValue = 1.0
        view.addSubview(glassView, positioned: .below, relativeTo: nil)
        
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor(calibratedWhite: 1.0, alpha: 0.04).cgColor
        
        let bottomFadeView = BottomFadeOverlayView(frame: .zero)
        bottomFadeView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bottomFadeView, positioned: .above, relativeTo: nil)
        NSLayoutConstraint.activate([
            bottomFadeView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bottomFadeView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottomFadeView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bottomFadeView.heightAnchor.constraint(equalToConstant: 36)
        ])
        
        State.main.panelPosition
            .distinctUntilChanged()
            .subscribe(onNext: { [weak self] position in
                let isCenter = position != .right
                self?.view.layer?.cornerRadius = isCenter ? 12 : 0
                self?.view.layer?.masksToBounds = isCenter
                self?.view.layer?.borderWidth = isCenter ? 0.75 : 0
                self?.view.layer?.borderColor = isCenter ? NSColor(calibratedWhite: 1.0, alpha: 0.22).cgColor : nil
                bottomFadeView.isHidden = !isCenter
                self?.view.window?.hasShadow = isCenter
                self?.view.window?.invalidateShadow()
            })
            .disposed(by: disposeBag)
    }
    
    override func viewWillAppear() {
        super.viewWillAppear()
        
        resetSelected()
    }
    
    override func viewDidAppear() {
        super.viewDidAppear()
        
        let isCenter = State.main.panelPosition.value != .right
        view.window?.hasShadow = isCenter
        view.window?.invalidateShadow()
    }
    
    func resetSelected() {
        selectionAnchor = nil
        selectionLead = nil
        pendingScrollRow = nil
        selectedIndexes.accept(IndexSet())
        if isViewLoaded && yippyHistoryView.numberOfRows > 0 {
            yippyHistoryView.scrollRowToVisible(0)
        }
    }
    
    func onGeneralHistoryChange(_ history: [HistoryItem], change: History.Change) {
        guard currentTab.value == .general else { return }
        applyHistoryChange(history, change: change)
    }
    
    func onPinnedHistoryChange(_ history: [HistoryItem], change: History.Change) {
        guard currentTab.value == .pinned else { return }
        applyHistoryChange(history, change: change)
    }
    
    private func applyHistoryChange(_ history: [HistoryItem], change: History.Change) {
        results.accept(history)
        switch change {
        case .insert(let i):
            if i == 0 {
                shiftSelectionDown(maxCount: history.count)
            }
        default: break
        }
    }
    
    func onAllChange(_ items: [HistoryItem], _ selection: (IndexSet, IndexSet)) {
        let didReloadData = items != self.yippyHistory.items || self.yippyHistory.history !== activeHistory
        if didReloadData {
            self.yippyHistory = YippyHistory(history: activeHistory, items: items)
            self.yippyHistoryView.reloadData(self.yippyHistory.items, isRichText: self.isRichText)
        }
        
        let itemCount = self.yippyHistory.items.count
        let validCurrent = selection.1.filteredIndexSet { $0 >= 0 && $0 < itemCount }
        let scrollRow = pendingScrollRow
        pendingScrollRow = nil
        
        if self.yippyHistoryView.selectedRowIndexes != validCurrent {
            self.yippyHistoryView.selectItems(validCurrent, scrollToRow: scrollRow)
        } else if let row = scrollRow, row >= 0 && row < itemCount {
            self.yippyHistoryView.scrollRowToVisible(row)
        }
        
        let validPrevious = selection.0.filteredIndexSet { $0 >= 0 && $0 < itemCount }
        let changedRows = validPrevious.symmetricDifference(validCurrent)
        let rowsToHighlight = didReloadData ? validCurrent.union(changedRows) : changedRows
        if !rowsToHighlight.isEmpty {
            self.yippyHistoryView.updateSelectionHighlights(forRows: rowsToHighlight)
        }
        
        if State.main.previewHistoryItem.value != nil {
            let previewIndex: Int?
            if let lead = selectionLead, validCurrent.contains(lead) {
                previewIndex = lead
            } else {
                previewIndex = validCurrent.first
            }
            if let idx = previewIndex {
                State.main.previewHistoryItem.accept(self.yippyHistory.items[idx])
            } else {
                State.main.previewHistoryItem.accept(nil)
            }
        }
    }
    
    func onShowsRichText(_ showsRichText: Bool) {
        isRichText = showsRichText
        yippyHistoryView.reloadData(yippyHistory.items, isRichText: isRichText)
        let validSelected = selectedIndexes.value.filteredIndexSet { $0 >= 0 && $0 < yippyHistory.items.count }
        if !validSelected.isEmpty {
            yippyHistoryView.selectItems(validSelected)
            yippyHistoryView.updateSelectionHighlights(forRows: validSelected)
        }
    }
    
    func bindHotKeyToYippyWindow(_ hotKey: YippyHotKey, disposeBag: DisposeBag) {
        State.main.isHistoryPanelShown
            .distinctUntilChanged()
            .subscribe(onNext: { [] in
                hotKey.isPaused = !$0
            })
            .disposed(by: disposeBag)
    }
    
    func goToNextItem() {
        incrementSelected()
    }
    
    func goToPreviousItem() {
        decrementSelected()
    }
    
    func pasteSelected() {
        let current = selectedIndexes.value
        let targetIndex: Int?
        if let lead = selectionLead, current.contains(lead), lead < yippyHistory.items.count {
            targetIndex = lead
        } else {
            targetIndex = self.yippyHistoryView.selected
        }
        if let selected = targetIndex {
            paste(selected: selected)
        }
    }
    
    func close() {
        State.main.isHistoryPanelShown.accept(false)
        State.main.previewHistoryItem.accept(nil)
        resetSelected()
    }
    
    private func shiftSelectionDown(maxCount: Int) {
        guard maxCount > 0 else {
            selectionAnchor = nil
            selectionLead = nil
            selectedIndexes.accept(IndexSet())
            return
        }
        let current = selectedIndexes.value
        if current.isEmpty {
            return
        }
        var shifted = IndexSet()
        for idx in current where idx + 1 < maxCount {
            shifted.insert(idx + 1)
        }
        if let anchor = selectionAnchor {
            selectionAnchor = min(anchor + 1, maxCount - 1)
        }
        if let lead = selectionLead {
            selectionLead = min(lead + 1, maxCount - 1)
        }
        selectedIndexes.accept(shifted)
    }
    
    private func incrementSelected() {
        guard yippyHistory.items.count > 0 else { return }
        let base = selectionLead ?? selectedIndexes.value.last
        let next = base.map { min($0 + 1, yippyHistory.items.count - 1) } ?? 0
        selectionAnchor = next
        selectionLead = next
        pendingScrollRow = next
        selectedIndexes.accept(IndexSet(integer: next))
    }
    
    private func decrementSelected() {
        guard yippyHistory.items.count > 0 else { return }
        let base = selectionLead ?? selectedIndexes.value.first
        let prev = base.map { max($0 - 1, 0) } ?? 0
        selectionAnchor = prev
        selectionLead = prev
        pendingScrollRow = prev
        selectedIndexes.accept(IndexSet(integer: prev))
    }
    
    func extendSelectionDown() {
        let count = yippyHistory.items.count
        guard count > 0 else { return }
        let anchor = min(selectionAnchor ?? selectedIndexes.value.first ?? 0, count - 1)
        selectionAnchor = anchor
        let currentLead = min(selectionLead ?? selectedIndexes.value.last ?? anchor, count - 1)
        let nextLead = min(currentLead + 1, count - 1)
        selectionLead = nextLead
        pendingScrollRow = nextLead
        let range = min(anchor, nextLead)...max(anchor, nextLead)
        selectedIndexes.accept(IndexSet(integersIn: range))
    }
    
    func extendSelectionUp() {
        let count = yippyHistory.items.count
        guard count > 0 else { return }
        let anchor = min(selectionAnchor ?? selectedIndexes.value.last ?? 0, count - 1)
        selectionAnchor = anchor
        let currentLead = min(selectionLead ?? selectedIndexes.value.first ?? anchor, count - 1)
        let nextLead = max(currentLead - 1, 0)
        selectionLead = nextLead
        pendingScrollRow = nextLead
        let range = min(anchor, nextLead)...max(anchor, nextLead)
        selectedIndexes.accept(IndexSet(integersIn: range))
    }
    
    private func paste(selected: Int) {
        self.close()
        yippyHistory.paste(selected: selected)
    }
    
    private func pasteAsPlainText(selected: Int) {
        self.close()
        yippyHistory.pasteAsPlainText(selected: selected)
    }
}

extension YippyViewController: YippyTableViewDelegate {
    func yippyTableView(_ yippyTableView: YippyTableView, selectedDidChange selected: IndexSet) {
        if selected.count == 1, let only = selected.first {
            selectionAnchor = only
            selectionLead = only
        } else if selected.count > 1 {
            if let anchor = selectionAnchor, selected.contains(anchor) {
                if selected.min() == anchor {
                    selectionLead = selected.max()
                } else if selected.max() == anchor {
                    selectionLead = selected.min()
                } else {
                    selectionLead = selected.last
                }
            } else {
                selectionAnchor = selected.first
                selectionLead = selected.last
            }
        } else {
            selectionAnchor = nil
            selectionLead = nil
        }
        pendingScrollRow = nil
        self.selectedIndexes.accept(selected)
    }
    
    func yippyTableView(_ yippyTableView: YippyTableView, copyItemAt index: Int) {
        guard index >= 0 && index < yippyHistory.items.count else { return }
        yippyHistory.copy(selected: index)
        selectionAnchor = nil
        selectionLead = nil
        pendingScrollRow = nil
        selectedIndexes.accept(IndexSet())
    }
    
    func yippyTableView(_ yippyTableView: YippyTableView, pasteAsPlainTextAt index: Int) {
        guard index >= 0 && index < yippyHistory.items.count else { return }
        pasteAsPlainText(selected: index)
    }
    
    func yippyTableView(_ yippyTableView: YippyTableView, pinItemsAt indexes: IndexSet) {
        guard currentTab.value == .general else { return }
        let validIndexes = indexes.filteredIndexSet { $0 >= 0 && $0 < yippyHistory.items.count }
        guard !validIndexes.isEmpty else { return }
        
        for index in validIndexes.reversed() {
            let item = yippyHistory.items[index]
            let unsavedData = item.allData().compactMapValues { $0 }
            let pinnedItem = HistoryItem(unsavedData: unsavedData, cache: State.main.pinnedHistory.cache)
            State.main.pinnedHistory.insertItem(pinnedItem, at: 0)
        }
        
        self.yippyTableView(yippyHistoryView, deleteItemsAt: validIndexes)
    }
    
    func yippyTableView(_ yippyTableView: YippyTableView, unpinItemsAt indexes: IndexSet) {
        guard currentTab.value == .pinned else { return }
        let validIndexes = indexes.filteredIndexSet { $0 >= 0 && $0 < yippyHistory.items.count }
        guard !validIndexes.isEmpty else { return }
        
        for index in validIndexes.reversed() {
            let item = yippyHistory.items[index]
            let unsavedData = item.allData().compactMapValues { $0 }
            let generalItem = HistoryItem(unsavedData: unsavedData, cache: State.main.history.cache)
            State.main.history.insertItem(generalItem, at: 0)
        }
        
        self.yippyTableView(yippyHistoryView, deleteItemsAt: validIndexes)
    }
    
    func yippyTableViewCanPin(_ yippyTableView: YippyTableView) -> Bool {
        return currentTab.value == .general
    }
    
    func yippyTableViewCanUnpin(_ yippyTableView: YippyTableView) -> Bool {
        return currentTab.value == .pinned
    }
    
    func yippyTableView(_ yippyTableView: YippyTableView, previewItemAt index: Int) {
        guard index >= 0 && index < yippyHistory.items.count else { return }
        State.main.previewHistoryItem.accept(yippyHistory.items[index])
    }
    
    func yippyTableView(_ yippyTableView: YippyTableView, deleteItemsAt indexes: IndexSet) {
        let validIndexes = indexes.filteredIndexSet { $0 >= 0 && $0 < yippyHistory.items.count }
        guard !validIndexes.isEmpty else { return }
        
        let currentSelection = self.selectedIndexes.value
        _ = yippyHistory.delete(selected: validIndexes)
        
        if currentSelection.isEmpty || !currentSelection.intersection(validIndexes).isEmpty {
            selectionAnchor = nil
            selectionLead = nil
            self.selectedIndexes.accept(IndexSet())
            return
        }
        
        var adjusted = IndexSet()
        for idx in currentSelection {
            let shift = validIndexes.count(in: 0..<idx)
            adjusted.insert(idx - shift)
        }
        selectionAnchor = adjusted.first
        selectionLead = adjusted.last
        self.selectedIndexes.accept(adjusted)
    }
    
    private func deleteAndAdjustSelection(at index: Int) {
        yippyTableView(yippyHistoryView, deleteItemsAt: IndexSet(integer: index))
    }
    
    func yippyTableView(_ yippyTableView: YippyTableView, didDoubleClickAt index: Int) {
        paste(selected: index)
    }
}

extension YippyViewController: HorizontalButtonsViewDelegate {
    func horizontalButtonsView(_ horizontalButtonsView: HorizontalButtonsView, didClickButtonAt i: Int) {
        guard let tab = HistoryTab(rawValue: i), tab != currentTab.value else { return }
        currentTab.accept(tab)
        State.main.previewHistoryItem.accept(nil)
        selectionAnchor = nil
        selectionLead = nil
        selectedIndexes.accept(IndexSet())
        results.accept(activeHistory.items)
        resetSelected()
    }
}

private final class BottomFadeOverlayView: NSView {
    private let gradientLayer = CAGradientLayer()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        gradientLayer.colors = [
            NSColor.black.withAlphaComponent(0.42).cgColor,
            NSColor.black.withAlphaComponent(0.16).cgColor,
            NSColor.black.withAlphaComponent(0.0).cgColor
        ]
        gradientLayer.locations = [0.0, 0.45, 1.0]
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 1.0)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func makeBackingLayer() -> CALayer {
        return gradientLayer
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        return nil
    }
}

private final class TransparentSlotScroller: NSScroller {
    override class var isCompatibleWithOverlayScrollers: Bool {
        return true
    }

    override func drawKnobSlot(in slotRect: NSRect, highlight flag: Bool) {}

    override func draw(_ dirtyRect: NSRect) {
        drawKnob()
    }
}
