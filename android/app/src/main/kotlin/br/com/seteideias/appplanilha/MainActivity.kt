package br.com.seteideias.appplanilha

import android.os.Bundle
import android.os.CancellationSignal
import android.os.ParcelFileDescriptor
import android.print.*
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "six/receipt")
            .setMethodCallHandler { call, result ->
                val bytes = call.arguments as? ByteArray
                if (call.method != "print" || bytes == null) {
                    result.notImplemented()
                } else {
                    val manager = getSystemService(PRINT_SERVICE) as PrintManager
                    manager.print("SIX", ReceiptAdapter(bytes), null)
                    result.success(null)
                }
            }
    }
}

private class ReceiptAdapter(private val bytes: ByteArray) : PrintDocumentAdapter() {
    override fun onLayout(old: PrintAttributes?, current: PrintAttributes,
                          signal: CancellationSignal, callback: LayoutResultCallback, extras: Bundle?) {
        if (signal.isCanceled) return callback.onLayoutCancelled()
        callback.onLayoutFinished(PrintDocumentInfo.Builder("SIX.pdf")
            .setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT)
            .setPageCount(PrintDocumentInfo.PAGE_COUNT_UNKNOWN).build(), old != current)
    }

    override fun onWrite(pages: Array<out PageRange>, destination: ParcelFileDescriptor,
                         signal: CancellationSignal, callback: WriteResultCallback) {
        Thread {
            try {
                ParcelFileDescriptor.AutoCloseOutputStream(destination).use {
                    if (!signal.isCanceled) it.write(bytes)
                }
                if (signal.isCanceled) callback.onWriteCancelled()
                else callback.onWriteFinished(arrayOf(PageRange.ALL_PAGES))
            } catch (_: java.io.IOException) {
                callback.onWriteFailed(null)
            }
        }.start()
    }
}
