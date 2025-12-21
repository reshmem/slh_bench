package com.example.slh_bench

import android.content.res.AssetManager
import android.os.Build
import android.os.Bundle
import android.widget.Button
import android.widget.ProgressBar
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.core.view.isVisible
import androidx.lifecycle.lifecycleScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import android.system.Os
import android.system.ErrnoException
import android.system.OsConstants
import java.io.File
import java.io.IOException

class MainActivity : AppCompatActivity() {
    private lateinit var outputView: TextView
    private lateinit var runButton: Button
    private lateinit var progressBar: ProgressBar

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        outputView = findViewById(R.id.outputView)
        runButton = findViewById(R.id.runButton)
        progressBar = findViewById(R.id.progressBar)

        runButton.setOnClickListener { runBenches() }
        runBenches()
    }

    private fun runBenches() {
        if (!runButton.isEnabled) return
        runButton.isEnabled = false
        progressBar.isVisible = true
        outputView.text = getString(R.string.running_benches_placeholder)

        lifecycleScope.launch {
            val result = withContext(Dispatchers.IO) {
                executeBenchmarks()
            }
            outputView.text = result
            progressBar.isVisible = false
            runButton.isEnabled = true
        }
    }

    private fun executeBenchmarks(): String {
        val nativeBinary = resolveNativeBinary()
        if (nativeBinary != null) {
            return try {
                runBench(nativeBinary)
            } catch (ioe: IOException) {
                "Failed to execute benches: ${ioe.localizedMessage}"
            }
        }

        val assetName = resolveAssetForDevice(assets)
            ?: return "Unable to locate slh_bench binary for this ABI.\n" +
                "Provide libslh_bench.so in jniLibs or an asset named slh_bench_<abi>."

        val candidates = listOfNotNull(filesDir, codeCacheDir).distinct()
        var lastError: String? = null
        for (dir in candidates) {
            val executableDir = pickExecutableDir(dir)
            if (executableDir == null) {
                lastError = "Unable to prepare executable directory in ${dir.absolutePath}."
                continue
            }
            val executable = File(executableDir, assetName.removePrefix("slh_bench_"))
            try {
                copyAssetToFile(assetName, executable)
                makeExecutable(executable)
                return runBench(executable)
            } catch (ioe: IOException) {
                lastError = "Failed to execute benches: ${ioe.localizedMessage}"
                if (isPermissionDenied(ioe)) {
                    continue
                }
                return lastError ?: "Failed to execute benches."
            }
        }
        return lastError ?: "Failed to execute benches."
    }

    private fun runBench(executable: File): String {
        val process = ProcessBuilder(executable.absolutePath)
            .redirectErrorStream(true)
            .start()

        val output = process.inputStream.bufferedReader().use { it.readText() }
        val exitCode = process.waitFor()

        return if (output.isBlank()) {
            "No output captured.\nProcess exited with code $exitCode."
        } else {
            "$output\nProcess exited with code $exitCode."
        }
    }

    private fun pickExecutableDir(baseDir: File): File? {
        val binDir = File(baseDir, "bench_bin")
        return if (binDir.exists() || binDir.mkdirs()) binDir else null
    }

    private fun makeExecutable(executable: File) {
        try {
            Os.chmod(executable.absolutePath, 0b111101101)
        } catch (err: ErrnoException) {
            executable.setExecutable(true, false)
            executable.setReadable(true, false)
        }
    }

    private fun resolveNativeBinary(): File? {
        val nativeDir = applicationInfo.nativeLibraryDir ?: return null
        val candidate = File(nativeDir, "libslh_bench.so")
        return if (candidate.exists()) candidate else null
    }

    private fun isPermissionDenied(ioe: IOException): Boolean {
        val message = ioe.localizedMessage ?: return false
        return message.contains("Permission denied", ignoreCase = true) ||
            message.contains("error = ${OsConstants.EACCES}", ignoreCase = true)
    }

    private fun copyAssetToFile(assetName: String, destination: File) {
        assets.open(assetName).use { input ->
            destination.outputStream().use { output ->
                input.copyTo(output)
            }
        }
    }

    private fun resolveAssetForDevice(assetManager: AssetManager): String? {
        val available = assetManager.list("")?.toSet().orEmpty()
        Build.SUPPORTED_ABIS.forEach { abi ->
            val candidate = "slh_bench_$abi"
            if (available.contains(candidate)) {
                return candidate
            }
        }
        return if (available.contains("slh_bench")) "slh_bench" else null
    }
}
