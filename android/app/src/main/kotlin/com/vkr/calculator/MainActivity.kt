package com.vkr.calculator

import android.content.Context
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val storageExecutor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.vkr.calculator/links")
            .setMethodCallHandler { call, result ->
                if (call.method == "openUrl") {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                            addCategory(Intent.CATEGORY_BROWSABLE)
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.vkr.calculator/storage")
            .setMethodCallHandler { call, result ->
                val appContext = applicationContext
                when (call.method) {
                    "load" -> {
                        storageExecutor.execute {
                            val saved = try {
                                appContext
                                    .getSharedPreferences("vkr_calc_prefs", Context.MODE_PRIVATE)
                                    .getString("app_state", null)
                            } catch (_: Exception) {
                                null
                            }
                            runOnUiThread { result.success(saved) }
                        }
                    }

                    "save" -> {
                        val state = call.argument<String>("state")
                        storageExecutor.execute {
                            try {
                                appContext
                                    .getSharedPreferences("vkr_calc_prefs", Context.MODE_PRIVATE)
                                    .edit()
                                    .putString("app_state", state)
                                    .commit()
                            } catch (_: Exception) {
                                // Ignore persistence write errors cleanly.
                            }
                            runOnUiThread { result.success(null) }
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        storageExecutor.shutdown()
        super.onDestroy()
    }
}
