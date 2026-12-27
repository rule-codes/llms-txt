import ASCII

extension Llmstxt {
    struct Nesting {
        let open: UInt8
        let close: UInt8
        private var depth = 0

        init(open: UInt8, close: UInt8) {
            self.open = open
            self.close = close
        }
    }
}

extension Llmstxt.Nesting {
    static var parentheses: Self {
        Self(open: ASCII.Character.Graphic.leftParenthesis, close: ASCII.Character.Graphic.rightParenthesis)
    }

    static var brackets: Self {
        Self(open: ASCII.Character.Graphic.leftBracket, close: ASCII.Character.Graphic.rightBracket)
    }

    var isBalanced: Bool { depth == 0 }

    mutating func admits(_ byte: UInt8) -> Bool {
        if byte == open {
            depth += 1
        } else if byte == close {
            guard depth > 0 else { return false }
            depth -= 1
        }
        return true
    }
}
