import ASCII
public import Byte
import IETF_RFC_3986

extension Llmstxt.File {
    public var bytes: [Byte] {
        [Byte](utf8: text)
    }

    private var text: String {
        var text = "# \(title)\n"
        if let summary {
            text += "\n"
            for line in summary.split(separator: "\n", omittingEmptySubsequences: false) {
                text += line.isEmpty ? ">\n" : "> \(line)\n"
            }
        }
        if let details {
            text += "\n\(details)\n"
        }
        for section in sections {
            text += "\n## \(section.title)\n"
            if !section.links.isEmpty {
                text += "\n"
            }
            for link in section.links {
                text += "- \(link.markdown)\n"
            }
        }
        return text
    }
}

extension Llmstxt.File: CustomStringConvertible {
    public var description: String { text }
}

extension Llmstxt.Link {
    var markdown: String {
        let destination = url.hasBalancedParentheses ? url.value : "<\(url.value)>"
        guard let note else { return "[\(name)](\(destination))" }
        return "[\(name)](\(destination)): \(note)"
    }
}

extension IETF.RFC.`3986`.URI {
    fileprivate var hasBalancedParentheses: Bool {
        var parentheses = Llmstxt.Nesting.parentheses
        return value.utf8.allSatisfy { parentheses.admits(Byte(bitPattern: $0)) } && parentheses.isBalanced
    }
}
