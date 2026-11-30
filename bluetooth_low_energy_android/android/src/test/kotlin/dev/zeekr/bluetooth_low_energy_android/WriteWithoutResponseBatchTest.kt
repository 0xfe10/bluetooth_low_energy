package dev.zeekr.bluetooth_low_energy_android

import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertSame

class WriteWithoutResponseBatchTest {
    private class Gatt {
        val packets = mutableListOf<ByteArray>()
        var pending: ((Result<Unit>) -> Unit)? = null
        var result: Result<Long>? = null
        var committed = 0L
        var starts = 0

        fun batch(rejection: Exception? = null) = WriteWithoutResponseBatch(
            1, byteArrayOf(1, 2, 3, 4, 5), 2,
            submit = { packet, callback ->
                check(pending == null)
                starts++
                if (rejection != null) throw rejection
                packets += packet
                pending = callback
            },
            completion = { result, committed ->
                this.result = result
                this.committed = committed
            },
        )

        fun complete(result: Result<Unit> = Result.success(Unit)) {
            val callback = checkNotNull(pending)
            pending = null
            callback(result)
        }
    }

    @Test
    fun waitsForEachCallbackAndWritesTheShortTailInOrder() {
        val gatt = Gatt()
        gatt.batch().start()
        assertEquals(1, gatt.starts)
        assertNull(gatt.result)
        gatt.complete()
        assertEquals(2, gatt.starts)
        gatt.complete()
        assertEquals(3, gatt.starts)
        assertNull(gatt.result)
        gatt.complete()
        assertContentEquals(byteArrayOf(1, 2, 3, 4, 5), gatt.packets.flatMap(ByteArray::toList).toByteArray())
        assertEquals(5L, gatt.result?.getOrThrow())
    }

    @Test
    fun cancelWaitsForTheOutstandingPacket() {
        val gatt = Gatt()
        val batch = gatt.batch()
        batch.start()
        batch.cancel()
        assertNull(gatt.result)
        gatt.complete()
        assertEquals(1, gatt.starts)
        assertEquals(2L, gatt.result?.getOrThrow())
        assertEquals(2L, gatt.committed)
    }

    @Test
    fun immediateAndCallbackFailuresStopSubmission() {
        val failure = IllegalStateException("write failed")
        val rejected = Gatt()
        rejected.batch(failure).start()
        assertSame(failure, rejected.result?.exceptionOrNull())
        assertEquals(0L, rejected.committed)
        val gatt = Gatt()
        gatt.batch().start()
        gatt.complete(Result.failure(failure))
        assertSame(failure, gatt.result?.exceptionOrNull())
        assertEquals(0L, gatt.committed)
        assertEquals(1, rejected.starts)
        assertEquals(1, gatt.starts)
    }

    @Test
    fun callbackFailureReportsOnlySuccessfulPriorWrites() {
        val gatt = Gatt()
        val failure = IllegalStateException("second packet failed")
        gatt.batch().start()
        gatt.complete()
        gatt.complete(Result.failure(failure))
        assertSame(failure, gatt.result?.exceptionOrNull())
        assertEquals(2L, gatt.committed)
        assertEquals(2, gatt.starts)
    }

    @Test
    fun disconnectIgnoresLateCompletion() {
        val gatt = Gatt()
        val batch = gatt.batch()
        batch.start()
        val disconnected = IllegalStateException("disconnected")
        batch.fail(disconnected)
        gatt.complete()
        assertSame(disconnected, gatt.result?.exceptionOrNull())
        assertEquals(0L, gatt.committed)
        assertEquals(1, gatt.starts)
    }
}
