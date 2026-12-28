import ASCII
import Byte

extension Llmstxt {
    struct Nesting {
        let open: ASCII.Code
        let close: ASCII.Code
        private var depth = 0

        init(open: ASCII.Code, close: ASCII.Code) {
            self.open = open
            self.close = close
        }
    }
}

extension Llmstxt.Nesting {
    static var parentheses: Self {
        Self(open: .leftParenthesis, close: .rightParenthesis)
    }

    static var brackets: Self {
        Self(open: .leftBracket, close: .rightBracket)
    }

    var isBalanced: Bool { depth == 0 }

    mutating func admits(_ byte: Byte) -> Bool {
        if byte == open.byte {
            depth += 1
        } else if byte == close.byte {
            guard depth > 0 else { return false }
            depth -= 1
        }
        return true
    }
}
