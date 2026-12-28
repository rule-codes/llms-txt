import ASCII
import Byte

extension Llmstxt {
    struct Line {
        let number: Int
        let bytes: ArraySlice<Byte>
    }
}

extension Llmstxt.Line {
    static func split(_ bytes: ArraySlice<Byte>) -> [Llmstxt.Line] {
        var lines: [Llmstxt.Line] = []
        var rest = bytes
        while !rest.isEmpty {
            let line = rest.prefix { $0 != ASCII.Code.lf.byte && $0 != ASCII.Code.cr.byte }
            lines.append(Llmstxt.Line(number: lines.count + 1, bytes: line))
            rest = rest.dropFirst(line.count)
            if rest.popFirst() == ASCII.Code.cr.byte, rest.first == ASCII.Code.lf.byte {
                rest = rest.dropFirst()
            }
        }
        return lines
    }
}

extension Llmstxt.Line {
    var isBlank: Bool {
        bytes.allSatisfy(ASCII.Classification.isWhitespace)
    }

    var indented: ArraySlice<Byte>? {
        var rest = bytes
        var spaces = 0
        while spaces < 3, rest.first == ASCII.Code.sp.byte {
            rest = rest.dropFirst()
            spaces += 1
        }
        guard let first = rest.first, !ASCII.Classification.isWhitespace(first) else {
            return nil
        }
        return rest
    }
}

extension Llmstxt.Line {
    var heading: (level: Int, content: ArraySlice<Byte>)? {
        guard let rest = indented else { return nil }
        let marks = rest.prefix(while: { $0 == ASCII.Code.numberSign.byte }).count
        guard (1...6).contains(marks) else { return nil }
        var content = rest.dropFirst(marks)
        if let first = content.first, !ASCII.Classification.isWhitespace(first) { return nil }
        content = content.trimmed
        var title = content
        while title.last == ASCII.Code.numberSign.byte { title = title.dropLast() }
        guard let last = title.last else { return (marks, title) }
        return (marks, ASCII.Classification.isWhitespace(last) ? title.trimmed : content)
    }

    var isSetextUnderline: Bool {
        guard let rest = indented?.trimmed, let first = rest.first else { return false }
        guard first == ASCII.Code.equalsSign.byte || first == ASCII.Code.hyphen.byte else {
            return false
        }
        return rest.allSatisfy { $0 == first }
    }

    var fence: Llmstxt.Fence? {
        guard let rest = indented else { return nil }
        let marker: ASCII.Code
        switch rest.first {
        case ASCII.Code.graveAccent.byte: marker = .graveAccent
        case ASCII.Code.tilde.byte: marker = .tilde
        default: return nil
        }
        let count = rest.prefix(while: { $0 == marker.byte }).count
        guard count >= 3 else { return nil }
        if marker == .graveAccent, rest.dropFirst(count).contains(marker.byte) { return nil }
        return Llmstxt.Fence(marker: marker, count: count)
    }

    func closes(_ fence: Llmstxt.Fence) -> Bool {
        guard let rest = indented?.trimmed else { return false }
        return rest.count >= fence.count && rest.allSatisfy { $0 == fence.marker.byte }
    }

    var quoted: ArraySlice<Byte>? {
        guard let rest = indented, rest.first == ASCII.Code.greaterThanSign.byte else { return nil }
        let content = rest.dropFirst()
        if let first = content.first, first == ASCII.Code.sp.byte || first == ASCII.Code.htab.byte {
            return content.dropFirst()
        }
        return content
    }

    var item: ArraySlice<Byte>? {
        guard let rest = indented, let first = rest.first else { return nil }
        let content: ArraySlice<Byte>
        if first == ASCII.Code.hyphen.byte || first == ASCII.Code.asterisk.byte
            || first == ASCII.Code.plusSign.byte
        {
            content = rest.dropFirst()
        } else {
            let digits = rest.prefix(while: ASCII.Classification.isDigit).count
            guard (1...9).contains(digits) else { return nil }
            let ordered = rest.dropFirst(digits)
            guard
                ordered.first == ASCII.Code.period.byte
                    || ordered.first == ASCII.Code.rightParenthesis.byte
            else { return nil }
            content = ordered.dropFirst()
        }
        if let next = content.first, !ASCII.Classification.isWhitespace(next) { return nil }
        return content.trimmed
    }

    var interruptsParagraph: Bool {
        heading != nil || item != nil || quoted != nil || fence != nil
    }
}

extension ArraySlice<Byte> {
    var trimmed: ArraySlice<Byte> {
        var result = self
        while let first = result.first, ASCII.Classification.isWhitespace(first) {
            result = result.dropFirst()
        }
        while let last = result.last, ASCII.Classification.isWhitespace(last) {
            result = result.dropLast()
        }
        return result
    }
}
