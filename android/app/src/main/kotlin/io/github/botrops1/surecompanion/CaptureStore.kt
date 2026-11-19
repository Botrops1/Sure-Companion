package io.github.botrops1.surecompanion

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import org.json.JSONObject
import java.io.File
import java.security.KeyStore
import java.security.MessageDigest
import java.util.UUID
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/** One notification of a watched app, as the listener caught it (decision Q25). */
data class Capture(
    val id: String,
    val packageName: String,
    val postedAt: Long,
    val title: String,
    val text: String,
)

/**
 * Notification captures waiting for the app (plan "Drafts and payment
 * notifications"). The listener cannot open the encrypted database, so each
 * capture is one file in the no-backup folder, encrypted with AES-GCM under a
 * key that lives in the Android Keystore and cannot be read out of it. The app
 * takes the files, turns them into drafts in its database, and then deletes
 * them. At most [MAX_FILES] wait; more are dropped and counted.
 *
 * Nothing here is ever logged: the files hold amounts and shop names.
 */
object CaptureStore {
    private const val KEY_ALIAS = "sure_companion_captures"
    private const val DIR = "notification_captures"
    private const val MAX_FILES = 100
    private const val MAX_CHARS = 1000
    private const val PREFS = "sure_companion_notification_reader"
    private const val KEY_DROPPED = "dropped"

    /** The same message again within this time makes no second capture. */
    private const val REPEAT_WINDOW_MS = 10 * 60 * 1000L
    private val recent = LinkedHashMap<String, Long>()

    private fun dir(c: Context): File = File(c.noBackupFilesDir, DIR).apply { mkdirs() }

    private fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    @Synchronized
    fun add(c: Context, packageName: String, postedAt: Long, title: String, text: String) {
        val t = title.take(MAX_CHARS)
        val x = text.take(MAX_CHARS)
        if (isRepeat(packageName, t, x, postedAt)) return
        val folder = dir(c)
        val waiting = folder.listFiles { f -> f.name.endsWith(".bin") }?.size ?: 0
        if (waiting >= MAX_FILES) {
            countDropped(c, 1)
            return
        }
        val id = UUID.randomUUID().toString()
        val json = JSONObject()
            .put("id", id)
            .put("package", packageName)
            .put("postedAt", postedAt)
            .put("title", t)
            .put("text", x)
            .toString()
        try {
            val bytes = encrypt(json.toByteArray(Charsets.UTF_8))
            val tmp = File(folder, "$id.tmp")
            tmp.writeBytes(bytes)
            if (!tmp.renameTo(File(folder, "$id.bin"))) {
                tmp.delete()
                countDropped(c, 1)
            }
        } catch (e: Exception) {
            countDropped(c, 1)
        }
    }

    /** Every waiting capture. A file that cannot be read any more is removed and counted. */
    @Synchronized
    fun all(c: Context): List<Capture> {
        val files = dir(c).listFiles { f -> f.name.endsWith(".bin") } ?: return emptyList()
        val list = ArrayList<Capture>()
        for (f in files.sortedBy { it.lastModified() }) {
            try {
                val o = JSONObject(String(decrypt(f.readBytes()), Charsets.UTF_8))
                list.add(
                    Capture(
                        id = o.getString("id"),
                        packageName = o.getString("package"),
                        postedAt = o.getLong("postedAt"),
                        title = o.optString("title"),
                        text = o.optString("text"),
                    )
                )
            } catch (e: Exception) {
                f.delete()
                countDropped(c, 1)
            }
        }
        return list
    }

    @Synchronized
    fun delete(c: Context, ids: List<String>) {
        val folder = dir(c)
        for (id in ids) {
            // Ids are UUIDs made here; anything else is ignored (no path tricks).
            if (!id.matches(Regex("^[0-9a-f-]{36}$"))) continue
            File(folder, "$id.bin").delete()
        }
    }

    /** Removes every waiting capture (the feature was switched off). */
    @Synchronized
    fun clear(c: Context) {
        dir(c).listFiles()?.forEach { it.delete() }
        synchronized(recent) { recent.clear() }
    }

    /** How many captures were dropped since the last call, then zero. */
    @Synchronized
    fun takeDropped(c: Context): Int {
        val n = prefs(c).getInt(KEY_DROPPED, 0)
        prefs(c).edit().putInt(KEY_DROPPED, 0).apply()
        return n
    }

    private fun countDropped(c: Context, n: Int) {
        val p = prefs(c)
        p.edit().putInt(KEY_DROPPED, p.getInt(KEY_DROPPED, 0) + n).apply()
    }

    private fun isRepeat(pkg: String, title: String, text: String, now: Long): Boolean {
        val digest = MessageDigest.getInstance("SHA-256")
            .digest("$pkg\u0000$title\u0000$text".toByteArray(Charsets.UTF_8))
            .joinToString("") { "%02x".format(it) }
        synchronized(recent) {
            val entries = recent.entries.iterator()
            while (entries.hasNext()) {
                if (now - entries.next().value > REPEAT_WINDOW_MS) entries.remove()
            }
            val seen = recent[digest]
            if (seen != null && now - seen <= REPEAT_WINDOW_MS) return true
            recent[digest] = now
            return false
        }
    }

    // ---- encryption --------------------------------------------------------

    private fun key(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey(KEY_ALIAS, null) as? SecretKey)?.let { return it }
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        generator.init(
            KeyGenParameterSpec.Builder(
                KEY_ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build()
        )
        return generator.generateKey()
    }

    /** 12 bytes IV, then the cipher text with its tag. */
    private fun encrypt(plain: ByteArray): ByteArray {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, key())
        return cipher.iv + cipher.doFinal(plain)
    }

    private fun decrypt(data: ByteArray): ByteArray {
        require(data.size > 12)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, data, 0, 12))
        return cipher.doFinal(data, 12, data.size - 12)
    }
}
