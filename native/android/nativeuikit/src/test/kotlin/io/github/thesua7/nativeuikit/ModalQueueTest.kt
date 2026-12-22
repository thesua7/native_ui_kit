package io.github.thesua7.nativeuikit

import io.github.thesua7.nativeuikit.core.Dismissible
import io.github.thesua7.nativeuikit.core.ModalQueue
import io.github.thesua7.nativeuikit.core.NativeUIException
import io.github.thesua7.nativeuikit.core.PresentationPolicy
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class ModalQueueTest {
    private class Handle : Dismissible {
        var dismissed = false

        override fun dismiss() {
            dismissed = true
        }
    }

    @Test
    fun queuePolicyShowsOneAtATime() {
        val queue = ModalQueue()
        val finishers = mutableListOf<() -> Unit>()
        val started = mutableListOf<Int>()
        repeat(3) { id ->
            queue.submit(PresentationPolicy.QUEUE, start = { finish ->
                started += id
                finishers += finish
                Handle()
            }, cancel = {})
        }
        assertEquals(listOf(0), started)
        assertEquals(2, queue.pendingCount)
        finishers[0]()
        assertEquals(listOf(0, 1), started)
        finishers[1]()
        finishers[2]()
        assertFalse(queue.isBusy)
    }

    @Test
    fun rejectPolicyThrowsBusy() {
        val queue = ModalQueue()
        queue.submit(PresentationPolicy.REJECT, start = { Handle() }, cancel = {})
        val error =
            assertThrows(NativeUIException::class.java) {
                queue.submit(PresentationPolicy.REJECT, start = { Handle() }, cancel = {})
            }
        assertEquals(NativeUIException.Code.BUSY, error.code)
    }

    @Test
    fun replacePolicyDismissesAndCancelsActive() {
        val queue = ModalQueue()
        val first = Handle()
        var cancelled = false
        var secondStarted = false
        queue.submit(PresentationPolicy.REPLACE, start = { first }, cancel = { cancelled = true })
        queue.submit(PresentationPolicy.REPLACE, start = {
            secondStarted = true
            Handle()
        }, cancel = {})
        assertTrue(first.dismissed)
        assertTrue(cancelled)
        assertTrue(secondStarted)
    }

    @Test
    fun cancelAllCancelsActiveAndPending() {
        val queue = ModalQueue()
        var cancels = 0
        queue.submit(PresentationPolicy.QUEUE, start = { Handle() }, cancel = { cancels++ })
        queue.submit(PresentationPolicy.QUEUE, start = { Handle() }, cancel = { cancels++ })
        queue.cancelAll()
        assertEquals(2, cancels)
        assertFalse(queue.isBusy)
        assertEquals(0, queue.pendingCount)
    }

    @Test
    fun startReturningNullAdvancesQueue() {
        val queue = ModalQueue()
        queue.submit(PresentationPolicy.QUEUE, start = { null }, cancel = {})
        assertFalse(queue.isBusy)
    }

    @Test
    fun lateFinishFromReplacedEntryIsIgnored() {
        val queue = ModalQueue()
        var firstFinish: (() -> Unit)? = null
        queue.submit(PresentationPolicy.REPLACE, start = { finish ->
            firstFinish = finish
            Handle()
        }, cancel = {})
        queue.submit(PresentationPolicy.REPLACE, start = { Handle() }, cancel = {})
        firstFinish?.invoke()
        assertTrue(queue.isBusy)
    }

    @Test
    fun ticketCancelsQueuedAndActiveRequestsAlone() {
        val queue = ModalQueue()
        val started = mutableListOf<Int>()
        val cancelled = mutableListOf<Int>()
        val dismissed = mutableListOf<Int>()
        val tickets =
            (0..2).map { id ->
                queue.submit(PresentationPolicy.QUEUE, start = {
                    started += id
                    Dismissible { dismissed += id }
                }, cancel = { cancelled += id })
            }
        tickets[1].cancel()
        assertEquals(listOf(1), cancelled)
        assertEquals(1, queue.pendingCount)
        tickets[0].cancel()
        assertEquals(listOf(0), dismissed)
        assertEquals(listOf(1, 0), cancelled)
        assertEquals(listOf(0, 2), started)
        tickets[0].cancel()
        assertEquals(listOf(1, 0), cancelled)
    }
}
