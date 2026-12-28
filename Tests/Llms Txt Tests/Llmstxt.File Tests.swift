import Byte
import IETF_RFC_3986
import Llms_Txt
import Testing

enum `Llmstxt.File Tests` {}

extension `Llmstxt.File Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Llmstxt.File Tests` {
    static let canonical = """
        # rule.law

        > Rules and the apps that apply them.

        Every app links to its own documentation.

        - Pages are Markdown.

        ## Apps

        - [All apps](https://rule.law/apps.md): Every app, by jurisdiction
        - [Search](/search.md)

        ## Optional

        - [Changelog](https://rule.law/changes.md): What changed, newest first

        """
}

extension `Llmstxt.File Tests`.Test.Unit {

    @Test
    func `a file reads into its title, summary, details and sections`() throws {
        let file = try Llmstxt.File(parsing: `Llmstxt.File Tests`.canonical)
        #expect(file.title == "rule.law")
        #expect(file.summary == "Rules and the apps that apply them.")
        #expect(file.details == "Every app links to its own documentation.\n\n- Pages are Markdown.")
        #expect(file.sections.map(\.title) == ["Apps", "Optional"])
        #expect(
            file.sections[0].links == [
                Llmstxt.Link("All apps", try IETF.RFC.`3986`.URI("https://rule.law/apps.md"), note: "Every app, by jurisdiction"),
                Llmstxt.Link("Search", try IETF.RFC.`3986`.URI("/search.md")),
            ]
        )
    }

    @Test
    func `a canonical file renders back to the same bytes`() throws {
        let bytes = [Byte](utf8: `Llmstxt.File Tests`.canonical)
        #expect(try Llmstxt.File(parsing: bytes).bytes == bytes)
    }

    @Test
    func `a built file renders the canonical form`() throws {
        let apps = try IETF.RFC.`3986`.URI("https://rule.law/apps.md")
        let file = Llmstxt.File(title: "rule.law", summary: "Rules and the apps that apply them.") {
            Llmstxt.Section("Apps") {
                Llmstxt.Link("All apps", apps, note: "Every app, by jurisdiction")
            }
            Llmstxt.Section("Empty")
        }
        #expect(
            String(decoding: file.bytes, as: UTF8.self) == """
                # rule.law

                > Rules and the apps that apply them.

                ## Apps

                - [All apps](https://rule.law/apps.md): Every app, by jurisdiction

                ## Empty

                """
        )
        #expect(try Llmstxt.File(parsing: file.bytes) == file)
    }

    @Test
    func `only the title is required`() throws {
        let file = try Llmstxt.File(parsing: "# Title\n")
        #expect(file == Llmstxt.File(title: "Title"))
        #expect(file.bytes == [Byte](utf8: "# Title\n"))
    }

    @Test
    func `a file without an H1 is refused`() {
        #expect(throws: Llmstxt.File.Error.missingTitle) { try Llmstxt.File(parsing: "") }
        #expect(throws: Llmstxt.File.Error.missingTitle) { try Llmstxt.File(parsing: "## Docs\n") }
        #expect(throws: Llmstxt.File.Error.missingTitle) { try Llmstxt.File(parsing: "Intro\n# Title\n") }
        #expect(throws: Llmstxt.File.Error.missingTitle) { try Llmstxt.File(parsing: "Title\n=====\n") }
        #expect(throws: Llmstxt.File.Error.missingTitle) { try Llmstxt.File(parsing: "#Title\n") }
    }

    @Test
    func `an empty title is refused`() {
        #expect(throws: Llmstxt.File.Error.emptyTitle(line: 2)) { try Llmstxt.File(parsing: "\n#   \n") }
        #expect(throws: Llmstxt.File.Error.emptyTitle(line: 1)) { try Llmstxt.File(parsing: "# ##\n") }
    }

    @Test
    func `the Optional section is marked but keeps its links`() throws {
        let file = try Llmstxt.File(parsing: `Llmstxt.File Tests`.canonical)
        #expect(file.sections.map(\.isOptional) == [false, true])
        #expect(file.optional?.links.map(\.name) == ["Changelog"])
        #expect(try Llmstxt.File(parsing: "# T\n\n## optional\n").optional == nil)
    }
}

extension `Llmstxt.File Tests`.Test.`Edge Case` {

    @Test
    func `a byte-order mark is skipped and never written`() throws {
        let file = try Llmstxt.File(parsing: [Byte](utf8: "\u{FEFF}# Title\n"))
        #expect(file.title == "Title")
        #expect(file.bytes == [Byte](utf8: "# Title\n"))
    }

    @Test
    func `bytes that are not UTF-8 are refused`() {
        #expect(throws: Llmstxt.File.Error.invalidUTF8) {
            try Llmstxt.File(parsing: [Byte](utf8: "# Title ") + [Byte](bitPatterns: [0xC3, 0x28] as [UInt8]))
        }
    }

    @Test
    func `CRLF and CR end lines, and rendering writes LF`() throws {
        let file = try Llmstxt.File(parsing: "# T\r\n\r\n> S\r## A\r\n- [a](/a)")
        #expect(file == Llmstxt.File(title: "T", summary: "S", sections: [Llmstxt.Section("A", links: [Llmstxt.Link("a", try IETF.RFC.`3986`.URI("/a"))])]))
        #expect(file.bytes == [Byte](utf8: "# T\n\n> S\n\n## A\n\n- [a](/a)\n"))
    }

    @Test
    func `an ATX closing sequence is not part of a title`() throws {
        #expect(try Llmstxt.File(parsing: "  # Title ##  \n").title == "Title")
        #expect(try Llmstxt.File(parsing: "# C#\n").title == "C#")
    }

    @Test
    func `the summary is the blockquote straight after the title, lazy lines included`() throws {
        let file = try Llmstxt.File(parsing: "# T\n\n> One\n>\n>   Two\nthree\n\n> Not the summary\n")
        #expect(file.summary == "One\n\n  Two\nthree")
        #expect(file.details == "> Not the summary")
        #expect(try Llmstxt.File(parsing: "# T\n\nText\n\n> Quote\n").summary == nil)
    }

    @Test
    func `an empty blockquote summary is refused`() {
        #expect(throws: Llmstxt.File.Error.emptySummary(line: 3)) { try Llmstxt.File(parsing: "# T\n\n>\n>  \n") }
    }

    @Test
    func `headings in the details are refused, unless inside a fenced code block`() throws {
        #expect(throws: Llmstxt.File.Error.heading(line: 3)) { try Llmstxt.File(parsing: "# T\n\n### Notes\n") }
        #expect(throws: Llmstxt.File.Error.heading(line: 3)) { try Llmstxt.File(parsing: "# T\n\n# Again\n") }
        #expect(throws: Llmstxt.File.Error.heading(line: 4)) { try Llmstxt.File(parsing: "# T\n\nNotes\n-----\n") }
        let file = try Llmstxt.File(parsing: "# T\n\n```sh\n# comment\n## not a section\n```\n\n- item\n---\n")
        #expect(file.details == "```sh\n# comment\n## not a section\n```\n\n- item\n---")
        #expect(file.sections.isEmpty)
    }

    @Test
    func `a section holds only list items and blank lines`() {
        #expect(throws: Llmstxt.File.Error.content(line: 4)) { try Llmstxt.File(parsing: "# T\n## A\n- [a](/a)\nMore text\n") }
        #expect(throws: Llmstxt.File.Error.heading(line: 3)) { try Llmstxt.File(parsing: "# T\n## A\n### B\n") }
        #expect(throws: Llmstxt.File.Error.heading(line: 3)) { try Llmstxt.File(parsing: "# T\n## A\n# B\n") }
        #expect(throws: Llmstxt.File.Error.emptySectionTitle(line: 2)) { try Llmstxt.File(parsing: "# T\n##\n") }
    }

    @Test
    func `a link refusal names its line`() {
        #expect(throws: Llmstxt.File.Error.link(.missingURL, line: 4)) {
            try Llmstxt.File(parsing: "# T\n## A\n- [a](/a)\n- [b]()\n")
        }
    }

    @Test
    func `every list marker is read, and rendering writes a hyphen`() throws {
        let file = try Llmstxt.File(parsing: "# T\n## A\n* [a](/a)\n+ [b](/b)\n1. [c](/c)\n2) [d](/d)\n")
        #expect(file.sections[0].links.map(\.name) == ["a", "b", "c", "d"])
        #expect(file.bytes == [Byte](utf8: "# T\n\n## A\n\n- [a](/a)\n- [b](/b)\n- [c](/c)\n- [d](/d)\n"))
    }

    @Test
    func `full page content under a section, as in an llms-full.txt, is refused`() {
        #expect(throws: Llmstxt.File.Error.content(line: 5)) {
            try Llmstxt.File(parsing: "# rule.law\n\n## Apps\n\nEvery app applies one rule.\n")
        }
    }
}

extension `Llmstxt.File Tests`.Test.Integration {

    @Test
    func `the llmstxt.org mock example reads`() throws {
        let file = try Llmstxt.File(
            parsing: """
                # Title

                > Optional description goes here

                Optional details go here

                ## Section name

                - [Link title](https://link_url): Optional link details

                ## Optional

                - [Link title](https://link_url)
                """
        )
        #expect(file.title == "Title")
        #expect(file.summary == "Optional description goes here")
        #expect(file.details == "Optional details go here")
        #expect(file.sections.map(\.title) == ["Section name", "Optional"])
        #expect(file.sections[0].links.first?.note == "Optional link details")
        #expect(file.optional?.links.first?.note == nil)
    }
}

extension `Llmstxt.File Tests`.Test.Integration {
    @Test
    func `a file describes itself as its text, and a tab after a quote mark is not part of the summary`() throws {
        let file = try Llmstxt.File(parsing: `Llmstxt.File Tests`.canonical)
        #expect(try Llmstxt.File(parsing: String(describing: file)) == file)
        let quoted = try Llmstxt.File(parsing: "# Title\n\n>\tSummary\n")
        #expect(quoted.summary == "Summary")
    }
}

extension `Llmstxt.File Tests`.Test.`Edge Case` {

    @Test
    func `a heading may be indented by three spaces and not by four`() throws {
        #expect(try Llmstxt.File(parsing: "   # Title\n").title == "Title")
        #expect(throws: Llmstxt.File.Error.missingTitle) { try Llmstxt.File(parsing: "    # Title\n") }
    }

    @Test
    func `six number signs make a heading and seven make text`() throws {
        #expect(throws: Llmstxt.File.Error.heading(line: 3)) { try Llmstxt.File(parsing: "# T\n\n###### Six\n") }
        #expect(try Llmstxt.File(parsing: "# T\n\n####### Seven\n").details == "####### Seven")
    }

    @Test(arguments: ["- item", "2. item", "```", "~~~", "=====", "-----"])
    func `a line that starts another block ends the summary`(line: String) throws {
        let file = try Llmstxt.File(parsing: "# T\n\n> Summary\n\(line)\n")
        #expect(file.summary == "Summary")
        #expect(file.details == line)
    }

    @Test
    func `a section straight after the summary ends it`() throws {
        let file = try Llmstxt.File(parsing: "# T\n> Summary\n## A\n")
        #expect(file == Llmstxt.File(title: "T", summary: "Summary", sections: [Llmstxt.Section("A")]))
    }

    @Test(arguments: ["-", "="])
    func `a line of one mark under text is a heading, and any other line is not`(mark: String) throws {
        #expect(throws: Llmstxt.File.Error.heading(line: 4)) { try Llmstxt.File(parsing: "# T\n\nNotes\n\(mark)\n") }
        #expect(try Llmstxt.File(parsing: "# T\n\nNotes\n\(mark)\(mark)x\n").details == "Notes\n\(mark)\(mark)x")
        #expect(try Llmstxt.File(parsing: "# T\n\nNotes\n\n\(mark)\(mark)\n").details == "Notes\n\n\(mark)\(mark)")
    }

    @Test
    func `a line under a list item, a quote or a code block does not make it a heading`() throws {
        for block in ["- item\nmore", "Text\n\n> quote\nmore", "Text\n- item\nmore", "Text\n```\ncode\n```"] {
            #expect(try Llmstxt.File(parsing: "# T\n\nIntro\n\n\(block)\n---\n").details == "Intro\n\n\(block)\n---")
        }
    }

    @Test
    func `text after a list is a paragraph again, so a line under it makes a heading`() {
        #expect(throws: Llmstxt.File.Error.heading(line: 6)) { try Llmstxt.File(parsing: "# T\n\n- item\n\nNotes\n---\n") }
    }

    @Test
    func `a code block ends only at its own mark, at least as long as it began`() throws {
        for block in ["````\n```\n## code\n````", "~~~\n```\n## code\n~~~", "```\n``` x\n## code\n````", "``` a~b\n## code\n```", "~~~ a`b\n## code\n~~~"] {
            let file = try Llmstxt.File(parsing: "# T\n\n\(block)\n## A\n")
            #expect(file.details == block)
            #expect(file.sections.map(\.title) == ["A"])
        }
    }

    @Test
    func `a blank line and a line indented by four spaces do not end a code block`() throws {
        let file = try Llmstxt.File(parsing: "# T\n\n```\n\n    ```\n## code\n```\n## A\n")
        #expect(file.details == "```\n\n    ```\n## code\n```")
        #expect(file.sections.map(\.title) == ["A"])
    }

    @Test
    func `a line indented by four spaces is text in the details and refused in a section`() throws {
        #expect(try Llmstxt.File(parsing: "# T\n\n    - code\n").details == "    - code")
        #expect(throws: Llmstxt.File.Error.content(line: 3)) { try Llmstxt.File(parsing: "# T\n## A\n    - [a](/a)\n") }
    }

    @Test
    func `two marks, or a backtick after the opening ones, do not open a code block`() throws {
        for line in ["``", "~~", "``` a`b"] {
            #expect(try Llmstxt.File(parsing: "# T\n\n\(line)\n## A\n").details == line)
        }
    }

    @Test
    func `blank lines around the details are not part of them`() throws {
        #expect(try Llmstxt.File(parsing: "\n \n# T\n\n\nNotes\n\n \t\n## A\n").details == "Notes")
        #expect(try Llmstxt.File(parsing: "# T\n\n\n").details == nil)
    }

    @Test
    func `a list number has one to nine digits, and a space follows every marker`() throws {
        #expect(try Llmstxt.File(parsing: "# T\n## A\n123456789. [a](/a)\n").sections[0].links.map(\.name) == ["a"])
        for line in ["1234567890. [a](/a)", "1.[a](/a)", "-[a](/a)", "1: [a](/a)", "1", ". [a](/a)"] {
            #expect(throws: Llmstxt.File.Error.content(line: 3)) { try Llmstxt.File(parsing: "# T\n## A\n\(line)\n") }
        }
    }

    @Test
    func `number signs that stand against a word stay in a title, and those after a space go`() throws {
        #expect(try Llmstxt.File(parsing: "# A ## B#\n").title == "A ## B#")
        #expect(try Llmstxt.File(parsing: "# A \t##\n").title == "A")
        #expect(try Llmstxt.File(parsing: "# T\n## A ##\n").sections.map(\.title) == ["A"])
    }

    @Test
    func `every line ending counts one line`() {
        for ending in ["\n", "\r", "\r\n"] {
            #expect(throws: Llmstxt.File.Error.content(line: 4)) {
                try Llmstxt.File(parsing: ["# T", "", "## A", "text"].joined(separator: ending))
            }
        }
    }

    @Test
    func `a summary of several lines renders one quote mark a line`() throws {
        let file = Llmstxt.File(title: "T", summary: "One\n\nTwo", details: "Notes")
        #expect(file.description == "# T\n\n> One\n>\n> Two\n\nNotes\n")
        #expect(try Llmstxt.File(parsing: file.bytes) == file)
    }
}
