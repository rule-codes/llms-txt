import Byte

extension Llmstxt {
    struct Parser {
        var rest: ArraySlice<Llmstxt.Line>
    }
}

extension Llmstxt.Parser {
    private mutating func skipBlankLines() {
        while let line = rest.first, line.isBlank { rest = rest.dropFirst() }
    }

    private static func text(_ lines: some Swift.Collection<ArraySlice<Byte>>) -> String {
        lines.map { String(decoding: $0, as: UTF8.self) }.joined(separator: "\n")
    }
}

extension Llmstxt.Parser {
    mutating func file() throws(Llmstxt.File.Error) -> Llmstxt.File {
        skipBlankLines()
        guard let line = rest.first, let heading = line.heading, heading.level == 1 else {
            throw .missingTitle
        }
        guard !heading.content.isEmpty else { throw .emptyTitle(line: line.number) }
        rest = rest.dropFirst()
        skipBlankLines()
        let summary = try self.summary()
        skipBlankLines()
        let details = try self.details()
        var sections: [Llmstxt.Section] = []
        while let line = rest.first, let heading = line.heading {
            guard !heading.content.isEmpty else { throw .emptySectionTitle(line: line.number) }
            rest = rest.dropFirst()
            sections.append(Llmstxt.Section(String(decoding: heading.content, as: UTF8.self), links: try links()))
        }
        return Llmstxt.File(
            title: String(decoding: heading.content, as: UTF8.self),
            summary: summary,
            details: details,
            sections: sections
        )
    }
}

extension Llmstxt.Parser {
    private mutating func summary() throws(Llmstxt.File.Error) -> String? {
        guard let first = rest.first, first.quoted != nil else { return nil }
        var content: [ArraySlice<Byte>] = []
        while let line = rest.first, !line.isBlank {
            if let quoted = line.quoted {
                content.append(quoted)
            } else if line.interruptsParagraph || line.isSetextUnderline {
                break
            } else {
                content.append(line.bytes)
            }
            rest = rest.dropFirst()
        }
        guard content.contains(where: { !$0.trimmed.isEmpty }) else {
            throw .emptySummary(line: first.number)
        }
        return Self.text(content)
    }
}

extension Llmstxt.Parser {
    private mutating func details() throws(Llmstxt.File.Error) -> String? {
        let start = rest
        var fence: Llmstxt.Fence?
        var paragraph = false
        var container = false
        while let line = rest.first {
            if let open = fence {
                if line.closes(open) { fence = nil }
                rest = rest.dropFirst()
                continue
            }
            if let heading = line.heading {
                guard heading.level == 2 else { throw .heading(line: line.number) }
                break
            }
            if line.isSetextUnderline, paragraph {
                throw .heading(line: line.number)
            }
            if let opened = line.fence {
                fence = opened
                paragraph = false
            } else if line.isBlank {
                paragraph = false
                container = false
            } else if line.item != nil || line.quoted != nil {
                container = true
                paragraph = false
            } else {
                paragraph = paragraph || !container
            }
            rest = rest.dropFirst()
        }
        var content = start.dropLast(rest.count)
        while let last = content.last, last.isBlank { content = content.dropLast() }
        return content.isEmpty ? nil : Self.text(content.map(\.bytes))
    }
}

extension Llmstxt.Parser {
    private mutating func links() throws(Llmstxt.File.Error) -> [Llmstxt.Link] {
        var links: [Llmstxt.Link] = []
        while let line = rest.first {
            if let heading = line.heading {
                guard heading.level == 2 else { throw .heading(line: line.number) }
                break
            }
            if !line.isBlank {
                guard let item = line.item else { throw .content(line: line.number) }
                do throws(Llmstxt.Link.Error) {
                    links.append(try Llmstxt.Link(item: item))
                } catch {
                    throw .link(error, line: line.number)
                }
            }
            rest = rest.dropFirst()
        }
        return links
    }
}
