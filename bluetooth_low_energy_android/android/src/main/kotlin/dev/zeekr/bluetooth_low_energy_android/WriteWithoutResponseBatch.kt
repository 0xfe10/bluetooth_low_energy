package dev.zeekr.bluetooth_low_energy_android

/** Advances only after Android has completed the outstanding GATT write. */
internal class WriteWithoutResponseBatch(
    val id: Long,
    private val value: ByteArray,
    private val packetSize: Int,
    private val submit: (ByteArray, (Result<Unit>) -> Unit) -> Unit,
    private val completion: (Result<Long>, Long) -> Unit,
) {
    private var offset = 0
    private var submitted = 0
    private var completed = false
    private var cancelled = false

    fun start() = writeNext()

    fun cancel() {
        cancelled = true
    }

    fun fail(error: Throwable) = finish(Result.failure(error))

    private fun writeNext() {
        if (cancelled || offset == value.size) {
            finish(Result.success(offset.toLong()))
            return
        }
        val end = offset + minOf(packetSize, value.size - offset)
        try {
            submit(value.copyOfRange(offset, end)) { result ->
                if (!completed) {
                    result.fold(
                        onSuccess = {
                            offset = end
                            writeNext()
                        },
                        onFailure = ::fail,
                    )
                }
            }
            submitted = end
        } catch (error: Exception) {
            fail(error)
        }
    }

    private fun finish(result: Result<Long>) {
        if (completed) return
        completed = true
        completion(result, submitted.toLong())
    }
}
