extension Llmstxt.File {
    public init(parsing text: some Swift.StringProtocol) throws(Llmstxt.File.Error) {
        self = try Self.parse(Array(text.utf8))
    }

    public init(parsing bytes: some Swift.Collection<UInt8>) throws(Llmstxt.File.Error) {
        self = try Self.parse(Array(bytes))
    }

    private static func parse(_ bytes: [UInt8]) throws(Llmstxt.File.Error) -> Llmstxt.File {
        let content = bytes.starts(with: [0xEF, 0xBB, 0xBF]) ? bytes.dropFirst(3) : bytes[...]
        do throws(UTF8.ValidationError) {
            _ = try UTF8Span(validating: content.span)
        } catch {
            throw .invalidUTF8
        }
        var parser = Llmstxt.Parser(rest: ArraySlice(Llmstxt.Line.split(content)))
        return try parser.file()
    }
}
