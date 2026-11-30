package dev.budget.budget

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import androidx.fragment.app.FragmentActivity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Automatic backup folder (spec V01) through the Storage Access Framework:
 * the user picks a folder once (ACTION_OPEN_DOCUMENT_TREE), the permission is
 * persisted, then files are written, listed and deleted with DocumentsContract.
 * Mirrors `SafBackupDestination` in lib/data/files/system_backup_destination.dart.
 */
class BackupFolderChannel(private val activity: FragmentActivity) {
    companion object {
        const val CHANNEL = "dev.budget/backup_folder"
        const val REQUEST_PICK = 4207
        const val AUTO_PREFIX = "budget-auto-"
        const val AUTO_SUFFIX = ".json"
        val AUTO_NAME = Regex("^budget-auto-\\d{4}-\\d{2}-\\d{2}\\.json$")
        const val MIME_JSON = "application/json"
    }

    private var pending: MethodChannel.Result? = null

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler(::onCall)
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pickFolder" -> pick(result)
            "write", "listAutoBackups", "delete" -> background(call, result)
            else -> result.notImplemented()
        }
    }

    private fun pick(result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", "A folder choice is already open", null)
            return
        }
        pending = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(
            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                Intent.FLAG_GRANT_PREFIX_URI_PERMISSION,
        )
        activity.startActivityForResult(intent, REQUEST_PICK)
    }

    /** Called by MainActivity.onActivityResult; true when the result was ours. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_PICK) return false
        val result = pending ?: return true
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return true
        }
        try {
            activity.contentResolver.takePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            )
            result.success(mapOf("uri" to uri.toString(), "name" to displayName(uri)))
        } catch (e: Exception) {
            result.error("pick_failed", e.javaClass.simpleName, null)
        }
        return true
    }

    /** "primary:Documents/Budget" becomes "Documents/Budget". */
    private fun displayName(tree: Uri): String {
        val id = DocumentsContract.getTreeDocumentId(tree)
        val path = id.substringAfter(':', "")
        return if (path.isNotEmpty()) path else id
    }

    private fun background(call: MethodCall, result: MethodChannel.Result) {
        Thread {
            try {
                val value = run(call)
                activity.runOnUiThread { result.success(value) }
            } catch (e: FolderNotFound) {
                activity.runOnUiThread { result.error("folder_not_found", null, null) }
            } catch (e: Exception) {
                activity.runOnUiThread { result.error("io_error", e.javaClass.simpleName, null) }
            }
        }.start()
    }

    private class FolderNotFound : Exception()

    private fun run(call: MethodCall): Any? {
        val tree = Uri.parse(call.argument<String>("uri") ?: throw IllegalArgumentException("uri"))
        requireAccess(tree)
        return when (call.method) {
            "write" -> {
                val name = call.argument<String>("name") ?: throw IllegalArgumentException("name")
                val bytes = call.argument<ByteArray>("bytes") ?: throw IllegalArgumentException("bytes")
                write(tree, name, bytes)
                null
            }
            "listAutoBackups" -> children(tree)
                .map { it.second }
                .filter { it.startsWith(AUTO_PREFIX) && it.endsWith(AUTO_SUFFIX) }
            "delete" -> {
                val name = call.argument<String>("name") ?: throw IllegalArgumentException("name")
                if (!AUTO_NAME.matches(name)) throw IllegalArgumentException("name")
                children(tree).filter { it.second == name }.forEach {
                    DocumentsContract.deleteDocument(
                        activity.contentResolver,
                        DocumentsContract.buildDocumentUriUsingTree(tree, it.first),
                    )
                }
                null
            }
            else -> throw IllegalArgumentException(call.method)
        }
    }

    /** The persisted permission must still be there (folder removed, app reinstalled). */
    private fun requireAccess(tree: Uri) {
        val granted = activity.contentResolver.persistedUriPermissions
            .any { it.uri == tree && it.isWritePermission }
        if (!granted) throw FolderNotFound()
    }

    /** (document id, display name) of the files directly inside the tree root. */
    private fun children(tree: Uri): List<Pair<String, String>> {
        val root = DocumentsContract.getTreeDocumentId(tree)
        val uri = DocumentsContract.buildChildDocumentsUriUsingTree(tree, root)
        val columns = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
        )
        val found = ArrayList<Pair<String, String>>()
        val cursor = (
            try {
                activity.contentResolver.query(uri, columns, null, null, null)
            } catch (e: Exception) {
                null
            }
            ) ?: throw FolderNotFound()
        cursor.use {
            while (it.moveToNext()) {
                val id = it.getString(0)
                val name = it.getString(1)
                if (id != null && name != null) found.add(id to name)
            }
        }
        return found
    }

    private fun write(tree: Uri, name: String, bytes: ByteArray) {
        val resolver = activity.contentResolver
        val existing = children(tree).firstOrNull { it.second == name }
        val target = if (existing != null) {
            DocumentsContract.buildDocumentUriUsingTree(tree, existing.first)
        } else {
            val root = DocumentsContract.buildDocumentUriUsingTree(
                tree,
                DocumentsContract.getTreeDocumentId(tree),
            )
            DocumentsContract.createDocument(resolver, root, MIME_JSON, name)
                ?: throw FolderNotFound()
        }
        // "wt": truncate, so a shorter file never keeps the tail of the older one.
        (resolver.openOutputStream(target, "wt") ?: throw FolderNotFound()).use {
            it.write(bytes)
        }
    }
}
