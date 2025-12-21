package com.slh_bench_rn

object RustBench {
    init {
        System.loadLibrary("slh_bench_ffi")
    }

    external fun runBench(): String
}
