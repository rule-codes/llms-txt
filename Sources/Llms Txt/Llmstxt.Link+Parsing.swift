import ASCII
import IETF_RFC_3986

extension Llmstxt.Link {
    init(item content: ArraySlice<UInt8>) throws(Llmstxt.Link.Error) {
        guard content.first == ASCII.Character.Graphic.leftBracket else { throw .missingLink }
        var rest = content.dropFirst()
        var brackets = Llmstxt.Nesting.brackets
        let name = rest.unescapedPrefix { brackets.admits($0) }
        rest = rest.dropFirst(name.count)
        guard !rest.isEmpty else { throw .unclosedName }
        guard !name.trimmed.isEmpty else { throw .emptyName }
        rest = rest.dropFirst()
        guard rest.first == ASCII.Character.Graphic.leftParenthesis else { throw .missingURL }
        let destination: ArraySlice<UInt8>
        (destination, rest) = try Self.destination(in: rest.dropFirst())
        guard !destination.isEmpty else { throw .missingURL }
        let url: IETF.RFC.`3986`.URI
        do throws(IETF.RFC.`3986`.Error) {
            url = try IETF.RFC.`3986`.URI(String(decoding: destination, as: UTF8.self))
        } catch {
            throw .invalidURL(error)
        }
        rest = rest.trimmed
        var note: String?
        if let first = rest.first {
            guard first == ASCII.Character.Graphic.colon else { throw .textAfterLink }
            let text = rest.dropFirst().trimmed
            guard !text.isEmpty else { throw .emptyNote }
            note = String(decoding: text, as: UTF8.self)
        }
        self.init(String(decoding: name, as: UTF8.self), url, note: note)
    }
}

extension Llmstxt.Link {
    private static func destination(
        in content: ArraySlice<UInt8>
    ) throws(Llmstxt.Link.Error) -> (ArraySlice<UInt8>, rest: ArraySlice<UInt8>) {
        var rest = content.drop(while: ASCII.Classification.isWhitespace)
        let destination: ArraySlice<UInt8>
        if rest.first == ASCII.Character.Graphic.lessThanSign {
            rest = rest.dropFirst()
            destination = rest.unescapedPrefix {
                $0 != ASCII.Character.Graphic.greaterThanSign && $0 != ASCII.Character.Graphic.lessThanSign
            }
            rest = rest.dropFirst(destination.count)
            guard rest.first == ASCII.Character.Graphic.greaterThanSign else { throw .unclosedURL }
            rest = rest.dropFirst()
        } else {
            var parentheses = Llmstxt.Nesting.parentheses
            destination = rest.unescapedPrefix {
                !ASCII.Classification.isWhitespace($0) && parentheses.admits($0)
            }
            rest = rest.dropFirst(destination.count)
        }
        rest = rest.drop(while: ASCII.Classification.isWhitespace)
        guard rest.first == ASCII.Character.Graphic.rightParenthesis else { throw .unclosedURL }
        return (destination, rest.dropFirst())
    }
}

extension ArraySlice<UInt8> {
    fileprivate func unescapedPrefix(while admits: (UInt8) -> Bool) -> ArraySlice<UInt8> {
        var isEscaped = false
        return prefix { byte in
            if isEscaped {
                isEscaped = false
                return true
            }
            isEscaped = byte == ASCII.Character.Graphic.reverseSolidus
            return admits(byte)
        }
    }
}
