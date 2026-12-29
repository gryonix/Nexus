package com.skaymer.gryonixnexus.app.ui

import com.skaymer.gryonixnexus.app.ui.design.NoteLead
import kotlin.test.assertEquals
import org.junit.jupiter.api.Test

class NoteLeadTests {
    @Test
    fun theFirstSentenceLeads() {
        assertEquals("One thing." to "Then the rest. And more.", NoteLead.split("One thing. Then the rest. And more."))
    }

    @Test
    fun aSingleSentenceHasNoRest() {
        assertEquals("Only this." to "", NoteLead.split("Only this."))
    }

    @Test
    fun versionsAndAbbreviationsWithoutSpaceDoNotCut() {
        assertEquals("Needs 1.2.3 or later." to "", NoteLead.split("Needs 1.2.3 or later."))
    }

    @Test
    fun japaneseStopsAlsoCut() {
        assertEquals("最初。" to "次。", NoteLead.split("最初。 次。"))
    }
}
