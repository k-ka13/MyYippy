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

class GeneralSettingsViewController: NSViewController, NSTextFieldDelegate {
    
    
    @IBOutlet var maxHistoryItemsPopUpButton: NSPopUpButton!
    @IBOutlet var showsRichTextButton: NSButton!
    @IBOutlet var pastesRichTextButton: NSButton!
    @IBOutlet var launchAtLoginButton: NSButton!
    
    private var fullViewSizeTextField: NSTextField!
    private var disposeBag = DisposeBag()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupMaxHistoryItemsPopUpButton()
        setupShowsRichTextButton()
        setupPastesRichTextButton()
        setupLaunchAtLoginButton()
        setupFullViewSizeField()
    }
    
    // MARK: Setup view
    
    private func setupMaxHistoryItemsPopUpButton() {
        maxHistoryItemsPopUpButton.removeAllItems()
        for val in Constants.settings.maxHistoryItemsOptions {
            maxHistoryItemsPopUpButton.addItem(withTitle: "\(val)")
        }
        
        State.main.history.maxItems.subscribe(onNext: onMaxHistoryItems).disposed(by: disposeBag)
        
        maxHistoryItemsPopUpButton.target = self
        maxHistoryItemsPopUpButton.action = #selector(onMaxItemsSelected)
        maxHistoryItemsPopUpButton.isEnabled = true
        maxHistoryItemsPopUpButton.autoenablesItems = true
    }
    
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
    
    private func setupLaunchAtLoginButton() {
        launchAtLoginButton.setAccessibilityIdentifier(Accessibility.identifiers.launchAtLoginButton)
        State.main.launchAtLogin.subscribe(onNext: onLaunchAtLogin).disposed(by: disposeBag)
        
        launchAtLoginButton.target = self
        launchAtLoginButton.action = #selector(onLaunchAtLoginButtonClicked)
    }
    
    private func setupFullViewSizeField() {
        if let oldBottom = view.constraints.first(where: {
            ($0.firstItem === view && $0.secondItem === launchAtLoginButton && $0.firstAttribute == .bottom) ||
            ($0.firstItem === launchAtLoginButton && $0.secondItem === view && $0.firstAttribute == .bottom)
        }) {
            oldBottom.isActive = false
        }
        
        let label = NSTextField(labelWithString: "Full View size (%):")
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        
        fullViewSizeTextField = NSTextField(string: "\(State.main.fullViewSizePercent.value)")
        fullViewSizeTextField.translatesAutoresizingMaskIntoConstraints = false
        fullViewSizeTextField.delegate = self
        fullViewSizeTextField.target = self
        fullViewSizeTextField.action = #selector(onFullViewSizeChanged)
        view.addSubview(fullViewSizeTextField)
        
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: launchAtLoginButton.bottomAnchor, constant: 14),
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            fullViewSizeTextField.centerYAnchor.constraint(equalTo: label.centerYAnchor),
            fullViewSizeTextField.leadingAnchor.constraint(equalTo: label.trailingAnchor, constant: 8),
            fullViewSizeTextField.widthAnchor.constraint(equalToConstant: 64),
            label.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -20)
        ])
    }
    
    // MARK: Bind to settings
    
    private func onMaxHistoryItems(_ maxItems: Int) {
        let newIndex = Constants.settings.maxHistoryItemsOptions.firstIndex(of: maxItems) ?? Constants.settings.maxHistoryItemsDefaultIndex
        if newIndex != maxHistoryItemsPopUpButton.indexOfSelectedItem {
            maxHistoryItemsPopUpButton.selectItem(at: newIndex)
        }
    }
    
    private func onShowsRichText(_ showsRichText: Bool) {
        showsRichTextButton.state = showsRichText ? .on : .off
    }
    
    private func onPastesRichText(_ pastesRichText: Bool) {
        pastesRichTextButton.state = pastesRichText ? .on : .off
    }
    
    private func onLaunchAtLogin(_ launchAtLogin: Bool) {
        launchAtLoginButton.state = launchAtLogin ? .on : .off
    }
    
    // MARK: Handle Actions
    
    @objc private func onMaxItemsSelected() {
        State.main.history.setMaxItems(Constants.settings.maxHistoryItemsOptions[maxHistoryItemsPopUpButton.indexOfSelectedItem])
    }
    
    @objc private func onShowsRichTextButtonClicked() {
        State.main.showsRichText.accept(showsRichTextButton.state == .on)
    }
    
    @objc private func onPastesRichTextButtonClicked() {
        State.main.pastesRichText.accept(pastesRichTextButton.state == .on)
    }
    
    @objc private func onLaunchAtLoginButtonClicked() {
        let launchAtLogin = launchAtLoginButton.state == .on
        State.main.launchAtLogin.accept(launchAtLogin)
        if launchAtLogin {
            LoginServiceKit.addLoginItems()
        }
        else {
            LoginServiceKit.removeLoginItems()
        }
    }
    
    func controlTextDidChange(_ obj: Notification) {
        applyFullViewSizeInput()
    }
    
    @objc private func onFullViewSizeChanged() {
        applyFullViewSizeInput()
    }
    
    private func applyFullViewSizeInput() {
        let trimmed = fullViewSizeTextField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if let value = Int(trimmed) {
            State.main.fullViewSizePercent.accept(value)
        }
    }
}
