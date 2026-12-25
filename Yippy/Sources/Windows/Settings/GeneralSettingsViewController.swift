//
//  GeneralSettingsViewController.swift
//  Yippy
//
//  Created by Matthew Davidson on 12/4/20.
//  Copyright © 2020 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa
import RxSwift

class GeneralSettingsViewController: NSViewController {
    
    @IBOutlet var showsRichTextButton: NSButton!
    @IBOutlet var pastesRichTextButton: NSButton!
    
    private var disposeBag = DisposeBag()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupShowsRichTextButton()
        setupPastesRichTextButton()
        setupClearHistoryButton()
    }
    
    // MARK: Setup view
    
    private func setupShowsRichTextButton() {
        State.main.showsRichText.subscribe(onNext: onShowsRichText).disposed(by: disposeBag)
        
        showsRichTextButton.target = self
        showsRichTextButton.action = #selector(onShowsRichTextButtonClicked)
    }
    
    private func setupPastesRichTextButton() {
        State.main.pastesRichText.subscribe(onNext: onPastesRichText).disposed(by: disposeBag)
        
        pastesRichTextButton.target = self
        pastesRichTextButton.action = #selector(onPastesRichTextButtonClicked)
    }
    
    private func setupClearHistoryButton() {
        if let oldBottom = view.constraints.first(where: {
            ($0.firstItem === view && $0.secondItem === pastesRichTextButton && $0.firstAttribute == .bottom) ||
            ($0.firstItem === pastesRichTextButton && $0.secondItem === view && $0.firstAttribute == .bottom)
        }) {
            oldBottom.isActive = false
        }
        
        let clearButton = NSButton(title: "Clear history (only general)", target: self, action: #selector(onClearHistoryClicked))
        clearButton.bezelStyle = .rounded
        clearButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(clearButton)
        
        NSLayoutConstraint.activate([
            clearButton.topAnchor.constraint(equalTo: pastesRichTextButton.bottomAnchor, constant: 18),
            clearButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            clearButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -20)
        ])
    }
    
    // MARK: Bind to settings
    
    private func onShowsRichText(_ showsRichText: Bool) {
        showsRichTextButton.state = showsRichText ? .on : .off
    }
    
    private func onPastesRichText(_ pastesRichText: Bool) {
        pastesRichTextButton.state = pastesRichText ? .on : .off
    }
    
    // MARK: Handle Actions
    
    @objc private func onShowsRichTextButtonClicked() {
        State.main.showsRichText.accept(showsRichTextButton.state == .on)
    }
    
    @objc private func onPastesRichTextButtonClicked() {
        State.main.pastesRichText.accept(pastesRichTextButton.state == .on)
    }
    
    @objc private func onClearHistoryClicked() {
        State.main.history.clear()
    }
}
