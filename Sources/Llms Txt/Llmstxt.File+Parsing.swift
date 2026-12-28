public import Byte

extension Llmstxt.File {
    public init(parsing text: some Swift.StringProtocol) throws(Llmstxt.File.Error) {
        self = try Self.parse([Byte](bitPatterns: text.utf8))
    }

    public init(parsing bytes: some Swift.Collection<Byte>) throws(Llmstxt.File.Error) {
        self = try Self.parse(Array(bytes))
    }

    private static let mark = [Byte](utf8: "\u{FEFF}")

    private static func parse(_ bytes: [Byte]) throws(Llmstxt.File.Error) -> Llmstxt.File {
        let content = bytes.starts(with: mark) ? bytes.dropFirst(mark.count) : bytes[...]
        do throws(UTF8.ValidationError) {
            try content.span.withUnsafeBufferPointer { bytes throws(UTF8.ValidationError) in
                try unsafe bytes.withMemoryRebound(to: UInt8.self) { units throws(UTF8.ValidationError) in
                    _ = try UTF8Span(validating: unsafe units.span)
                }
            }
        } catch {
            throw .invalidUTF8
        }
        var parser = Llmstxt.Parser(rest: ArraySlice(Llmstxt.Line.split(content)))
        return try parser.file()
    }
}
