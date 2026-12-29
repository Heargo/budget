package dev.budget.budget

import android.content.Intent
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

// FlutterFragmentActivity: BiometricPrompt needs a FragmentActivity.
class MainActivity : FlutterFragmentActivity() {
    private val backupFolder = BackupFolderChannel(this)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        BankingKeyChannel(this).register(flutterEngine.dartExecutor.binaryMessenger)
        backupFolder.register(flutterEngine.dartExecutor.binaryMessenger)
        SharingChannel(this).register(flutterEngine.dartExecutor.binaryMessenger)
    }

    @Deprecated("Forwarded to the backup folder picker")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!backupFolder.onActivityResult(requestCode, resultCode, data)) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
        }
    }
}
