package com.slh_bench_rn

import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.bridge.ReactContextBaseJavaModule
import com.facebook.react.bridge.ReactMethod
import java.util.concurrent.Executors

class RustBenchModule(reactContext: ReactApplicationContext) :
    ReactContextBaseJavaModule(reactContext) {

    private val executor = Executors.newSingleThreadExecutor()

    override fun getName(): String = "RustBench"

    @ReactMethod
    fun runBench(promise: Promise) {
        executor.execute {
            try {
                val output = RustBench.runBench()
                promise.resolve(output)
            } catch (ex: Exception) {
                promise.reject("bench_error", ex)
            }
        }
    }
}
