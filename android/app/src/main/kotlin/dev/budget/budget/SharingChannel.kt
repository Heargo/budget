package dev.budget.budget

import android.app.Activity
import android.content.Context
import android.net.wifi.WifiManager
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.codescanner.GmsBarcodeScannerOptions
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * What sharing the joint account needs from Android (ADR 0008): the QR code
 * reader (Google Code Scanner, no camera permission) and the Wi-Fi multicast
 * lock of the mDNS discovery.
 */
class SharingChannel(private val activity: Activity) {
    private var multicastLock: WifiManager.MulticastLock? = null

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, "dev.budget/qr_scanner").setMethodCallHandler { call, result ->
            if (call.method == "scan") scan(result) else result.notImplemented()
        }
        MethodChannel(messenger, "dev.budget/multicast_lock").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "acquire" -> {
                        acquire()
                        result.success(null)
                    }
                    "release" -> {
                        multicastLock?.takeIf { it.isHeld }?.release()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("multicast_lock", e.message, null)
            }
        }
    }

    private fun acquire() {
        val lock = multicastLock ?: run {
            val wifi = activity.applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
            wifi.createMulticastLock("budget").apply { setReferenceCounted(false) }
        }
        multicastLock = lock
        lock.acquire()
    }

    /** The text of the QR code read, or null when cancelled. */
    private fun scan(result: MethodChannel.Result) {
        val options = GmsBarcodeScannerOptions.Builder()
            .setBarcodeFormats(Barcode.FORMAT_QR_CODE)
            .build()
        GmsBarcodeScanning.getClient(activity, options)
            .startScan()
            .addOnSuccessListener { barcode -> result.success(barcode.rawValue) }
            .addOnCanceledListener { result.success(null) }
            .addOnFailureListener { e -> result.error("scan", e.message, null) }
    }
}
