package com.example.sleeptracker

import android.app.Activity
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val EXPORT_CHANNEL = "com.example.sleeptracker/export"
        private const val EXPORT_REQUEST = 1001
    }

    private var pendingExport: Pair<ByteArray, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EXPORT_CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method != "saveCsv") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            if (pendingExport != null) {
                result.error("export_busy", "已有导出任务正在进行", null)
                return@setMethodCallHandler
            }

            val fileName = call.argument<String>("fileName")
            val bytes = call.argument<ByteArray>("bytes")
            if (fileName == null || bytes == null) {
                result.error("invalid_arguments", "缺少 CSV 文件名或内容", null)
                return@setMethodCallHandler
            }

            pendingExport = bytes to result
            val intent =
                Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "text/csv"
                    putExtra(Intent.EXTRA_TITLE, fileName)
                    addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            }
            try {
                startActivityForResult(intent, EXPORT_REQUEST)
            } catch (error: Exception) {
                pendingExport = null
                result.error("launch_failed", "无法打开系统保存窗口", error.message)
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != EXPORT_REQUEST) return

        val export = pendingExport
        pendingExport = null
        if (export == null) return

        val (bytes, methodResult) = export
        if (resultCode != Activity.RESULT_OK) {
            methodResult.success(null)
            return
        }

        val uri = data?.data
        if (uri == null) {
            methodResult.error("missing_uri", "系统未返回保存位置", null)
            return
        }

        Thread {
            try {
                writeExport(uri, bytes)
                runOnUiThread { methodResult.success(uri.toString()) }
            } catch (error: Exception) {
                runOnUiThread {
                    methodResult.error("write_failed", "写入 CSV 失败", error.message)
                }
            }
        }.start()
    }

    private fun writeExport(uri: Uri, bytes: ByteArray) {
        val stream =
            contentResolver.openOutputStream(uri, "wt")
                ?: throw IllegalStateException("无法打开目标文件")
        stream.use { it.write(bytes) }
    }
}
