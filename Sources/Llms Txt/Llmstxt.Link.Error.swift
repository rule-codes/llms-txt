public import IETF_RFC_3986

extension Llmstxt.Link {
    @frozen public enum Error: Swift::Error, Equatable {
        case missingLink
        case unclosedName
        case emptyName
        case missingURL
        case unclosedURL
        case invalidURL(IETF.RFC.`3986`.Error)
        case textAfterLink
        case emptyNote
    }
}

extension Llmstxt.Link.Error: Swift.Hashable {}
