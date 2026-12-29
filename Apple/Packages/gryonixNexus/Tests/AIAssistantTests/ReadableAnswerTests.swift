import XCTest
@testable import AIAssistant

final class ReadableAnswerTests: XCTestCase {
    func testAnInventedJSONObjectBecomesParagraphsInOrder() {
        let answer = """
        What to check:
        ```json
        {
          "suggestion": "Look at disk usage first.",
          "description": "The server reports 25 % used.",
          "before_you_start": "Make sure you have \\"sudo\\"."
        }
        ```
        """
        let blocks = MarkdownBlocks.readable(MarkdownBlocks.parse(answer))
        XCTAssertEqual(blocks, [
            .paragraph("What to check:"),
            .paragraph("Look at disk usage first."),
            .paragraph("The server reports 25 % used."),
            .paragraph("Make sure you have \"sudo\"."),
        ])
    }

    func testARealCommandStaysACodeBlock() {
        let blocks = MarkdownBlocks.readable(MarkdownBlocks.parse("```sh\ndf -h /\n```"))
        XCTAssertEqual(blocks, [.code(language: "sh", text: "df -h /")])
    }

    func testBrokenJSONIsLeftAlone() {
        let blocks = MarkdownBlocks.readable(MarkdownBlocks.parse("```\n{ \"a\": \n```"))
        XCTAssertEqual(blocks.count, 1)
        guard case .code = blocks[0] else { return XCTFail("not code any more") }
    }

    func testTheRedactionMarkIsShownAsAWord() {
        XCTAssertEqual(MarkdownBlocks.hidingSecrets("needs [REDACTED] and [REDACTED JWT]", as: "hidden"),
                       "needs hidden and hidden")
    }

    func testThePromptForbidsDataFormats() {
        let prompt = AIPrompts.systemPrompt(languageName: "English")
        XCTAssertTrue(prompt.contains("Never answer in JSON"))
        XCTAssertTrue(prompt.contains("never repeat that mark"))
    }
}
