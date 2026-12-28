import Foundation

struct Video: Identifiable, Equatable {
    let id: String          // YouTube videoId
    let title: String
    let published: String

    var thumbnailURL: URL? {
        URL(string: "https://i.ytimg.com/vi/\(id)/mqdefault.jpg")
    }
    var watchURL: URL? {
        URL(string: "https://www.youtube.com/watch?v=\(id)")
    }
}

/// 最新影片抓取，唔使 API key。
/// 主路線：頻道影片頁 ytInitialData；後備：m.youtube.com、頻道ID頁、RSS。
/// 任何一條路線拎到片就用，全部失敗先拋錯畀畫面顯示提示，唔會閃退。
enum VideoService {
    static let channelID = "UCGpNQq0d5PWU9mOibTnYLkw"

    private static let pageURLs = [
        "https://www.youtube.com/@linyi_portfolio/videos?hl=zh-HK&gl=HK",
        "https://m.youtube.com/@linyi_portfolio/videos?hl=zh-HK&gl=HK",
        "https://www.youtube.com/channel/\(channelID)/videos?hl=zh-HK&gl=HK"
    ]
    private static let rssURL =
        "https://www.youtube.com/feeds/videos.xml?channel_id=\(channelID)"

    static func fetchLatestVideos() async throws -> [Video] {
        var lastError: Error = URLError(.badServerResponse)

        for urlString in pageURLs {
            do {
                let html = try await httpGet(urlString)
                let videos = parseChannelPage(html)
                if !videos.isEmpty { return videos }
            } catch {
                lastError = error
            }
        }

        do {
            let data = try await httpGetData(rssURL)
            let videos = RSSParser.parse(data)
            if !videos.isEmpty { return videos }
        } catch {
            lastError = error
        }

        throw lastError
    }

    // MARK: - HTTP

    private static func makeRequest(_ urlString: String) throws -> URLRequest {
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) "
                + "AppleWebKit/605.1.15 (KHTML, like Gecko) "
                + "Version/17.0 Mobile/15E148 Safari/604.1",
            forHTTPHeaderField: "User-Agent")
        request.setValue("zh-HK,zh;q=0.9", forHTTPHeaderField: "Accept-Language")
        return request
    }

    private static func httpGetData(_ urlString: String) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(for: makeRequest(urlString))
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        return data
    }

    private static func httpGet(_ urlString: String) async throws -> String {
        let data = try await httpGetData(urlString)
        // 頁面好大，只取頭 4MB，ytInitialData 喺前面已經夠
        let capped = data.prefix(4 * 1024 * 1024)
        return String(decoding: capped, as: UTF8.self)
    }

    // MARK: - 頻道頁解析

    private static func regex(_ pattern: String) -> NSRegularExpression? {
        try? NSRegularExpression(pattern: pattern)
    }

    private static func firstCapture(_ pattern: String, in text: String) -> String? {
        guard let re = regex(pattern),
              let match = re.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[range])
    }

    static func parseChannelPage(_ html: String) -> [Video] {
        // 手機版頁面會將 JSON hex-escape（\x22 代表引號等），先還原
        var page = html
        if let hex = regex(#"\\x([0-9a-fA-F]{2})"#) {
            let ns = page as NSString
            var result = ""
            var lastEnd = 0
            for match in hex.matches(in: page, range: NSRange(location: 0, length: ns.length)) {
                result += ns.substring(with: NSRange(location: lastEnd,
                                                     length: match.range.location - lastEnd))
                let hexString = ns.substring(with: match.range(at: 1))
                if let value = UInt8(hexString, radix: 16) {
                    result += String(UnicodeScalar(value))
                }
                lastEnd = match.range.location + match.range.length
            }
            result += ns.substring(from: lastEnd)
            page = result
        }

        guard let idRegex = regex(#""videoId":"([A-Za-z0-9_-]{11})""#) else { return [] }
        let nsPage = page as NSString
        var videos: [Video] = []
        var seen = Set<String>()

        for match in idRegex.matches(in: page, range: NSRange(location: 0, length: nsPage.length)) {
            if videos.count >= 20 { break }
            let videoID = nsPage.substring(with: match.range(at: 1))
            if seen.contains(videoID) { continue }
            seen.insert(videoID)

            // 喺 videoId 之後 2500 字內搵標題，冇標題即唔係影片卡，跳過
            let start = match.range.location + match.range.length
            let length = min(2500, nsPage.length - start)
            guard length > 0 else { continue }
            let segment = nsPage.substring(with: NSRange(location: start, length: length))

            let rawTitle = firstCapture(
                #""title":\{"runs":\[\{"text":"((?:[^"\\]|\\.)*)""#, in: segment)
                ?? firstCapture(
                #""title":\{"simpleText":"((?:[^"\\]|\\.)*)""#, in: segment)
            guard let rawTitle else { continue }

            var title = unescapeJSON(rawTitle)
            if title.isEmpty { title = "林逸風雲影片" }
            let published = firstCapture(
                #""publishedTimeText":\{"simpleText":"((?:[^"\\]|\\.)*)""#, in: segment)
                .map(unescapeJSON) ?? ""

            videos.append(Video(id: videoID, title: title, published: published))
        }
        return videos
    }

    private static func unescapeJSON(_ s: String) -> String {
        var out = ""
        var iterator = s.makeIterator()
        while let c = iterator.next() {
            if c == "\\", let e = iterator.next() {
                switch e {
                case "n": out.append("\n")
                case "t": out.append("\t")
                case "r": out.append("\r")
                case "u":
                    var hexDigits = ""
                    for _ in 0..<4 {
                        if let h = iterator.next() { hexDigits.append(h) }
                    }
                    if let value = UInt32(hexDigits, radix: 16),
                       let scalar = UnicodeScalar(value) {
                        out.append(Character(scalar))
                    }
                default: out.append(e)
                }
            } else {
                out.append(c)
            }
        }
        return out.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - RSS 後備解析

private final class RSSParser: NSObject, XMLParserDelegate {
    private var videos: [Video] = []
    private var currentID = ""
    private var currentTitle = ""
    private var currentPublished = ""
    private var currentElement = ""
    private var inEntry = false

    static func parse(_ data: Data) -> [Video] {
        let delegate = RSSParser()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        parser.parse()
        return delegate.videos
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attributeDict: [String: String]) {
        currentElement = elementName
        if elementName == "entry" {
            inEntry = true
            currentID = ""; currentTitle = ""; currentPublished = ""
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard inEntry else { return }
        let value = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        switch currentElement {
        case "yt:videoId": currentID = value
        case "title": if currentTitle.isEmpty { currentTitle = value }
        case "published": currentPublished = value
        default: break
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "entry", inEntry, !currentID.isEmpty {
            let title = currentTitle.isEmpty ? "林逸風雲影片" : currentTitle
            let date = String(currentPublished.prefix(10))
            videos.append(Video(id: currentID, title: title, published: date))
        }
        if elementName == "entry" { inEntry = false }
        currentElement = ""
    }
}
