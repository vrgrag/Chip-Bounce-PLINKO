package com.chipbounce.chipbouncegame

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// ============================================================
// MainActivity — WebView file-upload bridge
// ============================================================
// The gray WebView delegates <input type="file"> to this activity
// over a MethodChannel instead of pulling in file_picker.
// See gray_part_pitfalls.md §1 for why file_picker breaks compileSdk.
//
// The channel name MUST match lib/veneer/web_veneer.dart →
// _uploadChannel ("chipbounce/media_pick").
// ============================================================

class MainActivity : FlutterActivity() {
    private companion object {
        const val UPLOAD_CHANNEL = "chipbounce/media_pick"
        const val PICK_REQUEST = 0x4B10
    }

    private var awaitingPick: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPLOAD_CHANNEL)
            .setMethodCallHandler(::handleCall)
    }

    private fun handleCall(
        call: io.flutter.plugin.common.MethodCall,
        result: MethodChannel.Result,
    ) {
        when (call.method) {
            "pick" -> {
                val allowMultiple = call.argument<Boolean>("multiple") == true
                val requestedMimes = call.argument<List<String>>("mimeTypes").orEmpty()
                launchChooser(allowMultiple, requestedMimes, result)
            }
            else -> result.notImplemented()
        }
    }

    private fun launchChooser(
        allowMultiple: Boolean,
        requestedMimes: List<String>,
        result: MethodChannel.Result,
    ) {
        // Any prior in-flight pick is settled first so the WebView is
        // never left waiting for a Future that will never complete.
        awaitingPick?.success(emptyList<String>())
        awaitingPick = result

        val sanitised = requestedMimes.filter { it.contains("/") }
        val pickIntent = Intent(Intent.ACTION_GET_CONTENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, allowMultiple)
            type = when (sanitised.size) {
                0 -> "*/*"
                1 -> sanitised.first()
                else -> {
                    putExtra(Intent.EXTRA_MIME_TYPES, sanitised.toTypedArray())
                    "*/*"
                }
            }
        }

        val chooser = Intent.createChooser(pickIntent, null)
        try {
            startActivityForResult(chooser, PICK_REQUEST)
        } catch (throwable: Throwable) {
            awaitingPick = null
            result.success(emptyList<String>())
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_REQUEST) return

        val pending = awaitingPick ?: return
        awaitingPick = null

        if (resultCode != Activity.RESULT_OK || data == null) {
            pending.success(emptyList<String>())
            return
        }

        val picked = ArrayList<String>()
        val clip = data.clipData
        if (clip != null) {
            var idx = 0
            while (idx < clip.itemCount) {
                picked.add(clip.getItemAt(idx).uri.toString())
                idx += 1
            }
        } else {
            data.data?.let { picked.add(it.toString()) }
        }
        pending.success(picked)
    }
}
