//
//  HistoryItem.swift
//  Yippy
//
//  Created by Matthew Davidson on 9/10/19.
//  Copyright © 2019 MatthewDavidson. All rights reserved.
//

import Foundation
import Cocoa
import Quartz

/// Interface for an item that was on the pasteboard
class HistoryItem: NSObject {
    
    // MARK: - Private attributes
    
    /// Private variable for data that hasn't yet been saved to disk.
    private var _unsavedData: [NSPasteboard.PasteboardType: Data]?
    
    
    // MARK: - Public attributes
    
    /// The types of pasteboard data the item contains.
    let types: [NSPasteboard.PasteboardType]
    
    /// Data for the item that hasn't yet been saved to disk.
    ///
    /// This will be become `nil` when `startCaching()` is called to release it from memory.
    ///
    /// If you expect to need the items data after a call to `stopCaching(unsavedData:)` and the data is not saved to disk then you should should provide the data as an argument to `stopCaching(unsavedData:)`.
    var unsavedData: [NSPasteboard.PasteboardType: Data]? {
        return _unsavedData
    }
    
    /// The cache to load data from when requesting data and using caching.
    var cache: HistoryCache
    
    /// File system id. Unique name of the folder contains the data for this item
    let fsId: UUID
    
    /// Whether the item is being cached.
    var isCached: Bool {
        return cache.isItemRegistered(fsId)
    }
    
    static let historyItemIdType = NSPasteboard.PasteboardType(rawValue: "MatthewDavidson.Yippy.historyItemId")
    
    /// Static definition of whether the history items should write RTF data to the pasteboard.
    ///
    /// This value is used when determining the writable types for an item.
    static var pastesRichText = true

    private static let imageCache: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.countLimit = 40
        cache.totalCostLimit = 64 * 1024 * 1024
        return cache
    }()

    private static let rtfCache: NSCache<NSString, NSAttributedString> = {
        let cache = NSCache<NSString, NSAttributedString>()
        cache.countLimit = 80
        cache.totalCostLimit = 10 * 1024 * 1024
        return cache
    }()

    private static func clearRenderedCache(forId id: UUID) {
        let prefix = id.uuidString
        imageCache.removeObject(forKey: "\(prefix)_tiff" as NSString)
        imageCache.removeObject(forKey: "\(prefix)_png" as NSString)
        rtfCache.removeObject(forKey: prefix as NSString)
    }

    deinit {
        Self.clearRenderedCache(forId: fsId)
    }
    
    
    // MARK: - Constructors
    
    /// Creates a `HistoryItem` for an item that has not been saved to disk yet.
    ///
    /// It will be initialised with a unique id.
    ///
    /// - Parameter unsavedData: Pastebaord data that has not yet been saved to disk.
    /// - Parameter cache: `HistoryCache` to use for caching if this item starts using caching.
    init(unsavedData: [NSPasteboard.PasteboardType: Data], cache: HistoryCache) {
        self._unsavedData = unsavedData
        self.types = unsavedData.keys.map({$0})
        self.cache = cache
        self.fsId = UUID()
    }
    
    /// Creates a `HistoryItem` for an item that is saved to disk.
    ///
    /// - Parameter fsId: The unique id of the item.
    /// - Parameter types: The types of pasteboard data that this item contains.
    /// - Parameter cache: `HistoryCache` to use for caching.
    init(fsId: UUID, types: [NSPasteboard.PasteboardType], cache: HistoryCache) {
        self.fsId = fsId
        self._unsavedData = nil
        self.types = types
        self.cache = cache
        self.cache.registerItem(withId: fsId)
    }
    
    
    // MARK: - Public methods
    
    /// Returns the data for given type.
    ///
    /// If the data is available in `unsavedData` it will be returned.
    /// Otherwise if the item is not being cached, the data will be loaded from disk using the cache, but it will not be cached.
    /// Otherwise it will use the cache to get the data.
    ///
    /// - Parameter type: The type of pasteboard data to get.
    /// - Returns: The data if successful, otherwise `nil`.
    ///
    func data(forType type: NSPasteboard.PasteboardType) -> Data? {
        if !types.contains(type) {
            return nil
        }
        if let data = unsavedData, data.keys.contains(type) {
            return data[type]
        }
        return cache.data(withId: fsId, forType: type)
    }
    
    /// Requests all the data for the item.
    ///
    /// - Returns: A dictionary of all the data by calling `data(forType:)`.
    func allData() -> [NSPasteboard.PasteboardType: Data?] {
        var data = [NSPasteboard.PasteboardType: Data?]()
        for type in types {
            data[type] = self.data(forType: type)
        }
        return data
    }
    
    /// Starts caching the item.
    ///
    /// Deallocates the `unsavedData`. Assumes that the data has been saved to disk.
    func startCaching() {
        _unsavedData = nil
        cache.registerItem(withId: fsId)
    }
    
    /// Stops caching the item.
    ///
    /// - Parameter unsavedData: If the item's data is writen to disk this parameter can be ignored. But if itsn't then the `unsavedData` should be provided so it isn't lost.
    func stopCaching(unsavedData: [NSPasteboard.PasteboardType: Data]? = nil) {
        self._unsavedData = unsavedData
        cache.unregisterItem(withId: fsId)
        Self.clearRenderedCache(forId: fsId)
    }
    
    func getImage() -> NSImage? {
        if let image = getTiffImage() {
            return image
        }
        if let image = getPng() {
            return image
        }
        return nil
    }
    
    func getTiffImage() -> NSImage? {
        let key = "\(fsId.uuidString)_tiff" as NSString
        if let cached = Self.imageCache.object(forKey: key) {
            return cached
        }
        guard let tiffData = data(forType: .tiff),
              let image = NSImage(data: tiffData) else { return nil }
        let pixelBytes = (image.size.width.isFinite && image.size.height.isFinite)
            ? Int(max(0, image.size.width) * max(0, image.size.height) * 4)
            : 0
        let cost = max(tiffData.count, pixelBytes)
        Self.imageCache.setObject(image, forKey: key, cost: cost)
        return image
    }
    
    func getPlainString() -> String? {
        guard let data = data(forType: .string) else { return nil }
        return String(data: data, encoding: .utf8)
    }
    
    func getRtfAttributedString() -> NSAttributedString? {
        let key = fsId.uuidString as NSString
        if let cached = Self.rtfCache.object(forKey: key) {
            return cached
        }
        guard let data = data(forType: .rtf),
              let attrStr = NSAttributedString(rtf: data, documentAttributes: nil) else { return nil }
        Self.rtfCache.setObject(attrStr, forKey: key, cost: max(data.count, attrStr.length * 2))
        return attrStr
    }
    
    func getHtmlRawString() -> String? {
        guard let data = data(forType: .html) else { return nil }
        return String(data: data, encoding: .utf8)
    }
    
    func getHtmlAttributedString() -> NSAttributedString? {
        guard let data = data(forType: .html) else { return nil }
        return NSAttributedString(html: data, options: [NSAttributedString.DocumentReadingOptionKey.documentType: NSAttributedString.DocumentType.html], documentAttributes: nil)
    }
    
    func getUrl() -> URL? {
        guard let data = data(forType: .URL) else { return nil }
        return URL(dataRepresentation: data, relativeTo: nil)
    }
    
    func getFileUrl() -> URL? {
        guard let data = data(forType: .fileURL) else { return nil }
        return URL(dataRepresentation: data, relativeTo: nil)
    }
    
    func getPdf() -> PDFDocument? {
        guard let data = data(forType: .pdf) else { return nil }
        return PDFDocument(data: data)
    }
    
    func getPng() -> NSImage? {
        let key = "\(fsId.uuidString)_png" as NSString
        if let cached = Self.imageCache.object(forKey: key) {
            return cached
        }
        guard let data = data(forType: .png),
              let image = NSImage(data: data) else { return nil }
        let pixelBytes = (image.size.width.isFinite && image.size.height.isFinite)
            ? Int(max(0, image.size.width) * max(0, image.size.height) * 4)
            : 0
        let cost = max(data.count, pixelBytes)
        Self.imageCache.setObject(image, forKey: key, cost: cost)
        return image
    }
    
    func getFileIcon() -> NSImage? {
        guard let url = getFileUrl() else { return nil }
        return NSWorkspace.shared.icon(forFile: url.path)
    }

    func getParsedColor() -> NSColor? {
        guard getFileUrl() == nil, let raw = getPlainString() else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 40 else { return nil }

        if trimmed.hasPrefix("#") {
            let hex = String(trimmed.dropFirst())
            guard hex.allSatisfy({ $0.isHexDigit }), let value = UInt64(hex, radix: 16) else { return nil }
            switch hex.count {
            case 3:
                let r = ((value >> 8) & 0xF) * 17
                let g = ((value >> 4) & 0xF) * 17
                let b = (value & 0xF) * 17
                return NSColor(srgbRed: CGFloat(r) / 255.0, green: CGFloat(g) / 255.0, blue: CGFloat(b) / 255.0, alpha: 1.0)
            case 6:
                let r = (value >> 16) & 0xFF
                let g = (value >> 8) & 0xFF
                let b = value & 0xFF
                return NSColor(srgbRed: CGFloat(r) / 255.0, green: CGFloat(g) / 255.0, blue: CGFloat(b) / 255.0, alpha: 1.0)
            case 8:
                let r = (value >> 24) & 0xFF
                let g = (value >> 16) & 0xFF
                let b = (value >> 8) & 0xFF
                let a = value & 0xFF
                return NSColor(srgbRed: CGFloat(r) / 255.0, green: CGFloat(g) / 255.0, blue: CGFloat(b) / 255.0, alpha: CGFloat(a) / 255.0)
            default:
                return nil
            }
        }

        let lower = trimmed.lowercased()
        if (lower.hasPrefix("rgb(") || lower.hasPrefix("rgba(")) && lower.hasSuffix(")") {
            let startIdx = lower.index(lower.startIndex, offsetBy: lower.hasPrefix("rgba(") ? 5 : 4)
            let endIdx = lower.index(before: lower.endIndex)
            let parts = lower[startIdx..<endIdx].split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            if lower.hasPrefix("rgb("), parts.count == 3,
               let r = Int(parts[0]), let g = Int(parts[1]), let b = Int(parts[2]),
               (0...255).contains(r), (0...255).contains(g), (0...255).contains(b) {
                return NSColor(srgbRed: CGFloat(r) / 255.0, green: CGFloat(g) / 255.0, blue: CGFloat(b) / 255.0, alpha: 1.0)
            }
            if lower.hasPrefix("rgba("), parts.count == 4,
               let r = Int(parts[0]), let g = Int(parts[1]), let b = Int(parts[2]), let a = Double(parts[3]),
               (0...255).contains(r), (0...255).contains(g), (0...255).contains(b), (0.0...1.0).contains(a) {
                return NSColor(srgbRed: CGFloat(r) / 255.0, green: CGFloat(g) / 255.0, blue: CGFloat(b) / 255.0, alpha: CGFloat(a))
            }
            return nil
        }

        let parts = trimmed.split(separator: ",", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
        if parts.count == 3,
           let r = Int(parts[0]), let g = Int(parts[1]), let b = Int(parts[2]),
           (0...255).contains(r), (0...255).contains(g), (0...255).contains(b) {
            return NSColor(srgbRed: CGFloat(r) / 255.0, green: CGFloat(g) / 255.0, blue: CGFloat(b) / 255.0, alpha: 1.0)
        }

        return nil
    }
    
    private func isStringLink(string: String) -> Bool {
        let types: NSTextCheckingResult.CheckingType = [.link]
        let detector = try? NSDataDetector(types: types.rawValue)
        guard (detector != nil && string.count > 0) else { return false }
        if detector!.numberOfMatches(in: string, options: NSRegularExpression.MatchingOptions(rawValue: 0), range: NSMakeRange(0, string.count)) > 0 {
            return true
        }
        return false
    }
    
    private let richTextPasteboardTypes = [
        NSPasteboard.PasteboardType.rtf.rawValue,
        NSPasteboard.PasteboardType.html.rawValue,
        "public.utf16-external-plain-text",
        "org.chromium.web-custom-data",
    ]
}

// MARK: - HistoryItem+NSPasteboardWriting
extension HistoryItem: NSPasteboardWriting {
    func writableTypes(for pasteboard: NSPasteboard) -> [NSPasteboard.PasteboardType] {
        return types.filter{
            HistoryItem.pastesRichText || !richTextPasteboardTypes.contains($0.rawValue)
        } + [Self.historyItemIdType]
    }
    
    func pasteboardPropertyList(forType type: NSPasteboard.PasteboardType) -> Any? {
        if type == Self.historyItemIdType {
            return fsId.uuidString
        }
        return data(forType: type)
    }
    
    func writingOptions(forType type: NSPasteboard.PasteboardType, pasteboard: NSPasteboard) -> NSPasteboard.WritingOptions {
        return .promised
    }
}
