import Foundation

enum FetchError: LocalizedError {
    case invalidURL
    case unsupportedURL(String)
    case network(Error)
    case badResponse(Int)
    case decoding(Error)
    case empty

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "That doesn't look like a valid URL."
        case .unsupportedURL(let msg): return msg
        case .network(let e): return "Network error: \(e.localizedDescription)"
        case .badResponse(let code): return "Server returned \(code)."
        case .decoding(let e): return "Couldn't parse the response: \(e.localizedDescription)"
        case .empty: return "Nothing to read at that URL."
        }
    }
}

struct ArticleFetcher {
    // Pulls article-shaped text from a supported URL. Currently handles
    // x.com / twitter.com status URLs via the public syndication endpoint
    // (no auth required, same one used by react-tweet). X "Articles" and
    // arbitrary URLs aren't supported here — surface a friendly error so
    // the UI can offer the paste-text fallback.
    static func fetch(from url: URL) async throws -> Article {
        guard let host = url.host?.lowercased() else { throw FetchError.invalidURL }

        let isX = host == "x.com" || host == "twitter.com"
            || host.hasSuffix(".x.com") || host.hasSuffix(".twitter.com")
        guard isX else {
            throw FetchError.unsupportedURL("This URL isn't from X. Paste the text instead.")
        }

        if let tweetID = extractTweetID(from: url) {
            return try await fetchTweet(id: tweetID, sourceURL: url)
        }

        if url.path.contains("/i/article/") {
            throw FetchError.unsupportedURL(
                "X Articles can't be fetched without login. Open the article in X, copy the text, then use Paste Text."
            )
        }

        throw FetchError.unsupportedURL("Unrecognized X URL. Paste the text instead.")
    }

    private static func extractTweetID(from url: URL) -> String? {
        let parts = url.pathComponents.filter { $0 != "/" }
        guard let statusIdx = parts.firstIndex(of: "status"),
              parts.index(after: statusIdx) < parts.endIndex else {
            return nil
        }
        let id = parts[parts.index(after: statusIdx)]
        return id.allSatisfy(\.isNumber) ? id : nil
    }

    private static func fetchTweet(id: String, sourceURL: URL) async throws -> Article {
        let token = syndicationToken(forTweetId: id)
        var comps = URLComponents(string: "https://cdn.syndication.twimg.com/tweet-result")!
        comps.queryItems = [
            URLQueryItem(name: "id", value: id),
            URLQueryItem(name: "lang", value: "en"),
            URLQueryItem(name: "token", value: token),
        ]
        guard let endpoint = comps.url else { throw FetchError.invalidURL }

        var request = URLRequest(url: endpoint)
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15",
            forHTTPHeaderField: "User-Agent"
        )

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw FetchError.network(error)
        }

        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw FetchError.badResponse(http.statusCode)
        }

        let decoded: SyndicationTweet
        do {
            decoded = try JSONDecoder().decode(SyndicationTweet.self, from: data)
        } catch {
            throw FetchError.decoding(error)
        }

        let body = decoded.flattenedText()
        guard !body.isEmpty else { throw FetchError.empty }

        return Article(
            sourceURL: sourceURL,
            author: decoded.user?.displayName,
            title: nil,
            body: body
        )
    }

    // Port of the algorithm used by react-tweet:
    //   ((Number(id) / 1e15) * Math.PI).toString(36).replace(/(0+|\.)/g, '')
    static func syndicationToken(forTweetId id: String) -> String {
        guard let n = Double(id) else { return "" }
        let value = (n / 1e15) * .pi
        let raw = base36(value)
        return raw.replacingOccurrences(
            of: "[0\\.]+",
            with: "",
            options: .regularExpression
        )
    }

    private static func base36(_ value: Double) -> String {
        let digits = Array("0123456789abcdefghijklmnopqrstuvwxyz")
        let absVal = abs(value)
        let intPart = floor(absVal)
        var frac = absVal - intPart

        var intStr = ""
        var ip = UInt64(intPart)
        if ip == 0 {
            intStr = "0"
        } else {
            while ip > 0 {
                intStr = String(digits[Int(ip % 36)]) + intStr
                ip /= 36
            }
        }

        guard frac > 0 else { return intStr }
        var fracStr = "."
        for _ in 0..<12 {
            frac *= 36
            let d = Int(floor(frac))
            frac -= Double(d)
            fracStr.append(digits[min(max(d, 0), 35)])
        }
        return intStr + fracStr
    }
}

// Minimal shape of the syndication response we care about.
private struct SyndicationTweet: Decodable {
    let text: String?
    let user: User?
    let quoted_tweet: QuotedTweet?
    let entities: Entities?

    struct User: Decodable {
        let name: String?
        let screen_name: String?
        var displayName: String? {
            if let name, !name.isEmpty {
                if let handle = screen_name { return "\(name) (@\(handle))" }
                return name
            }
            return screen_name.map { "@\($0)" }
        }
    }

    struct QuotedTweet: Decodable {
        let text: String?
        let user: User?
    }

    struct Entities: Decodable {
        let urls: [URLEntity]?
        struct URLEntity: Decodable {
            let url: String
            let expanded_url: String?
        }
    }

    func flattenedText() -> String {
        var body = expandShortLinks(text ?? "")
        if let q = quoted_tweet, let qt = q.text, !qt.isEmpty {
            let prefix = q.user?.displayName.map { "Quoting \($0): " } ?? "Quoting: "
            body += "\n\n" + prefix + expandShortLinks(qt)
        }
        return body.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func expandShortLinks(_ s: String) -> String {
        guard let entities, let urls = entities.urls else { return s }
        var out = s
        for entity in urls {
            if let expanded = entity.expanded_url {
                out = out.replacingOccurrences(of: entity.url, with: expanded)
            }
        }
        return out
    }
}
