package com.skaymer.gryonixnexus.aiassistant

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class ReadableAnswerTest {
    @Test
    fun anInventedJsonObjectBecomesParagraphsInOrder() {
        val answer = """
            What to check:
            ```json
            {
              "suggestion": "Look at disk usage first.",
              "description": "The server reports 25 % used.",
              "before_you_start": "Make sure you have \"sudo\"."
            }
            ```
        """.trimIndent()
        assertEquals(
            listOf(
                MarkdownBlock.Paragraph("What to check:"),
                MarkdownBlock.Paragraph("Look at disk usage first."),
                MarkdownBlock.Paragraph("The server reports 25 % used."),
                MarkdownBlock.Paragraph("Make sure you have \"sudo\"."),
            ),
            MarkdownBlocks.readable(MarkdownBlocks.parse(answer)),
        )
    }

    @Test
    fun aRealCommandStaysACodeBlock() {
        assertEquals(
            listOf(MarkdownBlock.Code("sh", "df -h /")),
            MarkdownBlocks.readable(MarkdownBlocks.parse("```sh\ndf -h /\n```")),
        )
    }

    @Test
    fun theRedactionMarkIsShownAsAWord() {
        assertEquals("needs hidden and hidden",
            MarkdownBlocks.hidingSecrets("needs [REDACTED] and [REDACTED JWT]", "hidden"))
    }

    @Test
    fun thePromptForbidsDataFormats() {
        val prompt = AIPrompts.systemPrompt("English")
        assertTrue("Never answer in JSON" in prompt)
        assertTrue("never repeat that mark" in prompt)
    }
}
