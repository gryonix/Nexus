package com.skaymer.gryonixnexus.app.ui

import com.skaymer.gryonixnexus.servercontrol.ServerProblem
import org.junit.jupiter.api.Test
import kotlin.test.assertEquals

class ProblemSummaryModeTests {
    private val all = ServerProblem.entries.toList()
    private val counts = mapOf(ServerProblem.SERVICE_DOWN to 1)

    @Test
    fun storedChoiceWins() {
        assertEquals(ProblemSummaryMode.NEVER, ProblemSummaryMode.resolve("never", true))
    }

    @Test
    fun oldSwitchCarriesOver() {
        assertEquals(ProblemSummaryMode.ALWAYS, ProblemSummaryMode.resolve(null, true))
        assertEquals(ProblemSummaryMode.NEVER, ProblemSummaryMode.resolve(null, false))
    }

    @Test
    fun freshInstallShowsOnlyProblems() {
        assertEquals(ProblemSummaryMode.PROBLEMS, ProblemSummaryMode.resolve(null, null))
    }

    @Test
    fun problemsModeKeepsNonZeroAndChosenTiles() {
        assertEquals(listOf(ServerProblem.SERVICE_DOWN), ProblemSummaryMode.PROBLEMS.tiles(all, counts, null))
        assertEquals(
            listOf(ServerProblem.UNREACHABLE, ServerProblem.SERVICE_DOWN),
            ProblemSummaryMode.PROBLEMS.tiles(all, counts, ServerProblem.UNREACHABLE),
        )
        assertEquals(emptyList(), ProblemSummaryMode.PROBLEMS.tiles(all, emptyMap(), null))
    }

    @Test
    fun alwaysAndNever() {
        assertEquals(all, ProblemSummaryMode.ALWAYS.tiles(all, emptyMap(), null))
        assertEquals(emptyList(), ProblemSummaryMode.NEVER.tiles(all, counts, null))
    }
}
