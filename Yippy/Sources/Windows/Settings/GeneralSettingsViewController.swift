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
    
    
    @IBOutlet var maxHistoryItemsPopUpButton: NSPopUpButton!
    @IBOutlet var showsRichTextButton: NSButton!
    @IBOutlet var pastesRichTextButton: NSButton!
    @IBOutlet var launchAtLoginButton: NSButton!
    
    private var fullViewSizePopUpButton: NSPopUpButton!
    private var disposeBag = DisposeBag()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupMaxHistoryItemsPopUpButton()
        setupFullViewSizePopUpButton()
        setupShowsRichTextButton()
        setupPastesRichTextButton()
        setupLaunchAtLoginButton()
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
    
    private func setupFullViewSizePopUpButton() {
        fullViewSizePopUpButton = NSPopUpButton(frame: .zero, pullsDown: false)
        fullViewSizePopUpButton.translatesAutoresizingMaskIntoConstraints = false
        for val in Constants.settings.fullViewSizeOptions {
            fullViewSizePopUpButton.addItem(withTitle: "\(val)")
        }
        fullViewSizePopUpButton.target = self
        fullViewSizePopUpButton.action = #selector(onFullViewSizeSelected)
        view.addSubview(fullViewSizePopUpButton)
        
        let label = NSTextField(labelWithString: "Full View window size (% of screen):")
        label.alignment = .left
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        
        let maxItemsLabel = view.subviews.compactMap { $0 as? NSTextField }.first { $0.stringValue == "Maximum number of items saved:" }
        let richTextLabel = view.subviews.compactMap { $0 as? NSTextField }.first { $0.stringValue == "Rich text:" }
        
        if let maxItemsLabel = maxItemsLabel, let richTextLabel = richTextLabel {
            for constraint in view.constraints {
                let isRichTextTop = (constraint.firstItem === richTextLabel && constraint.secondItem === maxItemsLabel && constraint.firstAttribute == .top) ||
                    (constraint.firstItem === maxItemsLabel && constraint.secondItem === richTextLabel && constraint.secondAttribute == .top)
                let isLaunchTop = (constraint.firstItem === launchAtLoginButton && constraint.secondItem === pastesRichTextButton && constraint.firstAttribute == .top) ||
                    (constraint.firstItem === pastesRichTextButton && constraint.secondItem === launchAtLoginButton && constraint.secondAttribute == .top)
                let isLaunchBottom = (constraint.firstItem === view && constraint.secondItem === launchAtLoginButton && constraint.firstAttribute == .bottom) ||
                    (constraint.firstItem === launchAtLoginButton && constraint.secondItem === view && constraint.firstAttribute == .bottom)
                if isRichTextTop || isLaunchTop || isLaunchBottom {
                    constraint.isActive = false
                }
            }
            
            NSLayoutConstraint.activate([
                label.topAnchor.constraint(equalTo: maxItemsLabel.bottomAnchor, constant: 14),
                label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
                fullViewSizePopUpButton.centerYAnchor.constraint(equalTo: label.centerYAnchor),
                fullViewSizePopUpButton.leadingAnchor.constraint(equalTo: label.trailingAnchor, constant: 8),
                launchAtLoginButton.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 16),
                richTextLabel.topAnchor.constraint(equalTo: launchAtLoginButton.bottomAnchor, constant: 18),
                pastesRichTextButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -20)
            ])
        }
        
        State.main.fullViewSizePercent.subscribe(onNext: onFullViewSizePercent).disposed(by: disposeBag)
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
    
    private func onFullViewSizePercent(_ percent: Int) {
        let newIndex = Constants.settings.fullViewSizeOptions.firstIndex(of: percent) ?? Constants.settings.fullViewSizeDefaultIndex
        if newIndex != fullViewSizePopUpButton.indexOfSelectedItem {
            fullViewSizePopUpButton.selectItem(at: newIndex)
        }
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
    
    @objc private func onFullViewSizeSelected() {
        let index = fullViewSizePopUpButton.indexOfSelectedItem
        guard index >= 0 && index < Constants.settings.fullViewSizeOptions.count else { return }
        State.main.fullViewSizePercent.accept(Constants.settings.fullViewSizeOptions[index])
    }
}
