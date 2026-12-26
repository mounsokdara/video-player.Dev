package com.mounsokdara.video_player.accessibility.livecaption.aimodeltranscribe.importmodel

import android.app.AlertDialog
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import com.mounsokdara.video_player.accessibility.livecaption.ModelStore
import com.mounsokdara.video_player.accessibility.livecaption.aimodeltranscribe.ClassicActivity
import com.mounsokdara.video_player.accessibility.livecaption.aimodeltranscribe.ModelActions

/**
 * Import custom Whisper AI model files into the app private
 * data directory (files/livecaption/). No external storage permission required.
 */
class ImportActivity : ClassicActivity() {
    private val reqFiles = 4101
    private val reqFolder = 4102
    private val actions = ModelActions(this) { rebuild() }

    override val screenTitle: String get() = "Import AI model"

    override fun build() {
        addRow("Import from folder", "Finds every Whisper model in the folder and its subfolders", chevron()) {
            startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), reqFolder)
        }
        addRow("Import files", "Select the encoder (.onnx), decoder (.onnx) and tokens.txt", chevron()) {
            val pick = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "*/*"
                putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
            }
            startActivityForResult(pick, reqFiles)
        }
        addHeader("Imported models")
        val imported = ModelStore.installedModels(this).filter { ModelStore.isImported(this, it.id) }
        actions.addRows(imported) { title, sub, onClick -> addRow(title, sub, chevron(), onClick) }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        actions.onActivityResult(requestCode, resultCode, data)
        if (resultCode != RESULT_OK || data == null) return
        when (requestCode) {
            reqFolder -> {
                val tree = data.data ?: return
                scan { scanFolder(tree, DocumentsContract.getTreeDocumentId(tree), 0) }
            }
            reqFiles -> {
                val clip = data.clipData
                val uris = if (clip != null) (0 until clip.itemCount).map { clip.getItemAt(it).uri } else listOfNotNull(data.data)
                scan { ModelStore.findModels("custom", uris.map { ModelStore.Source(displayName(it), it) }) }
            }
        }
    }

    private fun scan(find: () -> List<ModelStore.Found>) {
        var found = emptyList<ModelStore.Found>()
        actions.runBusy("Looking for models", { found = find() }) {
            if (found.isEmpty()) actions.toast("No complete model found. It needs an encoder, a decoder and tokens.txt")
            else importNext(found, 0)
        }
    }

    private fun scanFolder(tree: Uri, documentId: String, depth: Int): List<ModelStore.Found> {
        val files = ArrayList<ModelStore.Source>()
        val folders = ArrayList<String>()
        val columns = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
        )
        contentResolver.query(DocumentsContract.buildChildDocumentsUriUsingTree(tree, documentId), columns, null, null, null)?.use { c ->
            while (c.moveToNext()) {
                val id = c.getString(0)
                if (c.getString(2) == DocumentsContract.Document.MIME_TYPE_DIR) folders.add(id)
                else files.add(ModelStore.Source(c.getString(1), DocumentsContract.buildDocumentUriUsingTree(tree, id)))
            }
        }
        val name = displayName(DocumentsContract.buildDocumentUriUsingTree(tree, documentId))
        val found = ModelStore.findModels(name, files)
        return if (depth >= 3) found else found + folders.flatMap { scanFolder(tree, it, depth + 1) }
    }

    /** One model at a time, so each duplicate gets its own question. */
    private fun importNext(found: List<ModelStore.Found>, index: Int) {
        val model = found.getOrNull(index) ?: return
        val next = { importNext(found, index + 1) }
        if (ModelStore.state(model.id).downloading) {
            actions.toast("${model.id} is downloading, skipped")
            next()
        } else if (!ModelStore.exists(this, model.id)) {
            copy(model, model.id, next)
        } else {
            AlertDialog.Builder(this)
                .setTitle("\"${model.id}\" already exists")
                .setMessage("Replace the installed model, or keep both by renaming the new one?")
                .setCancelable(false)
                .setPositiveButton("Replace") { _, _ -> copy(model, model.id, next) }
                .setNeutralButton("Rename") { _, _ ->
                    actions.askName("New name", ModelStore.freeId(this, model.id), next) { copy(model, it, next) }
                }
                .setNegativeButton("Skip") { _, _ -> next() }
                .show()
        }
    }

    private fun copy(model: ModelStore.Found, id: String, next: () -> Unit) {
        actions.runBusy("Importing $id", { ModelStore.importModel(this, id, model.files) }) {
            actions.toast("Imported $id")
            next()
        }
    }

    private fun displayName(uri: Uri): String {
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
            if (c.moveToFirst()) {
                val i = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (i >= 0) return c.getString(i) ?: "file"
            }
        }
        return uri.lastPathSegment ?: "file"
    }
}
