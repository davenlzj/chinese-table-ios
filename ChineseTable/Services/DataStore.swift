import Foundation
import UIKit

final class DataStore {
    static let shared = DataStore()

    let data: AppData
    private let imageCache = NSCache<NSString, UIImage>()

    private init() {
        guard let url = Bundle.main.url(forResource: "app_data", withExtension: "json") else {
            fatalError("缺少 Resources/app_data.json，请确认 Xcode 的 Copy Bundle Resources 已包含该文件")
        }
        do {
            let raw = try Data(contentsOf: url)
            self.data = try JSONDecoder().decode(AppData.self, from: raw)
        } catch {
            fatalError("app_data.json 解码失败: \(error)")
        }
        imageCache.countLimit = 120
    }

    func dish(_ id: Int) -> Dish? {
        data.dishes.first { $0.id == id }
    }

    func seasoning(_ name: String) -> Seasoning? {
        data.seasonings.first { $0.name == name }
    }

    func regionName(_ code: String) -> String {
        data.regions.first { $0.code == code }?.name ?? code
    }

    func channelsFor(_ code: String) -> [String] {
        (data.regions.first { $0.code == code } ?? data.regions.last)?.channels ?? []
    }

    /// 把 "images/dish-001.jpg"、"audio/dish-053.mp3" 解析为 bundle 资源 URL
    func bundleURL(_ path: String) -> URL? {
        guard !path.isEmpty else { return nil }
        let parts = path.split(separator: "/")
        if parts.count == 2 {
            let dir = String(parts[0])
            let file = String(parts[1])
            let ext = (file as NSString).pathExtension
            let name = (file as NSString).deletingPathExtension
            return Bundle.main.url(forResource: name, withExtension: ext, subdirectory: dir)
        }
        return Bundle.main.url(forResource: path, withExtension: nil)
    }

    func image(_ path: String) -> UIImage? {
        if let hit = imageCache.object(forKey: path as NSString) { return hit }
        guard let url = bundleURL(path), let img = UIImage(contentsOfFile: url.path) else { return nil }
        imageCache.setObject(img, forKey: path as NSString)
        return img
    }

    /// 读取 sidecar VTT 的纯文本，用作字幕文稿
    func subtitleText(_ path: String) -> String {
        guard let url = bundleURL(path),
              let raw = try? String(contentsOf: url, encoding: .utf8) else { return "" }
        var lines: [String] = []
        var seenHeader = false
        for line in raw.split(separator: "\n", omittingEmptySubsequences: false) {
            let s = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if s.isEmpty { continue }
            if s.hasPrefix("WEBVTT") { seenHeader = true; continue }
            if !seenHeader { continue }
            if s.contains("-->") || s.range(of: "^\\d+$", options: .regularExpression) != nil { continue }
            let clean = s.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            if !lines.contains(clean) { lines.append(clean) }
        }
        return lines.joined(separator: "\n")
    }
}
