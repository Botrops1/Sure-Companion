package io.github.botrops1.surecompanion

import android.app.Notification
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * Reads the payment notifications of the apps the user chose (decision Q25).
 *
 * Android hands a notification listener EVERY notification, so the filter is the
 * first thing that runs: a notification of any app that is not watched is
 * dropped before its title or text is read. Ongoing notifications and group
 * summaries are dropped too. Of a watched app's notification only the title and
 * the text are kept, encrypted, in [CaptureStore] until the app takes them.
 *
 * The component is disabled in the manifest and enabled only while the feature
 * is switched on in the app, so with the feature off Android does not start it,
 * even if notification access is still granted. Nothing here is ever logged.
 */
class PaymentNotificationListener : NotificationListenerService() {
    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        val s = sbn ?: return
        val pkg = s.packageName ?: return
        if (pkg == packageName) return
        if (pkg !in NotificationReaderPrefs.watched(this)) return
        val n = s.notification ?: return
        if (s.isOngoing) return
        if (n.flags and Notification.FLAG_GROUP_SUMMARY != 0) return
        val extras = n.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
        val big = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()
        val text = if (!big.isNullOrBlank()) big
        else extras.getCharSequence(Notification.EXTRA_TEXT)?.toString().orEmpty()
        if (title.isBlank() && text.isBlank()) return
        CaptureStore.add(applicationContext, pkg, s.postTime, title, text)
        NotificationReaderBridge.capturesChanged()
    }
}

/** The list of watched packages, written by the app. */
object NotificationReaderPrefs {
    private const val PREFS = "sure_companion_notification_reader"
    private const val KEY_WATCHED = "watched"

    fun watched(c: Context): Set<String> =
        c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getStringSet(KEY_WATCHED, emptySet()) ?: emptySet()

    fun setWatched(c: Context, packages: List<String>) {
        c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putStringSet(KEY_WATCHED, packages.toSet())
            .apply()
    }
}

/** Switching the listener on and off, and telling a running app about new captures. */
object NotificationReaderBridge {
    /** Set by MainActivity while the app's engine runs. */
    @Volatile
    var onCapturesChanged: (() -> Unit)? = null

    fun capturesChanged() {
        val callback = onCapturesChanged ?: return
        Handler(Looper.getMainLooper()).post { callback() }
    }

    private fun component(c: Context) = ComponentName(c, PaymentNotificationListener::class.java)

    fun isEnabled(c: Context): Boolean =
        c.packageManager.getComponentEnabledSetting(component(c)) ==
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED

    fun setEnabled(c: Context, enabled: Boolean) {
        c.packageManager.setComponentEnabledSetting(
            component(c),
            if (enabled) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            PackageManager.DONT_KILL_APP,
        )
        if (enabled) {
            try {
                NotificationListenerService.requestRebind(component(c))
            } catch (e: Exception) {
                // Access not granted yet: Android binds once the user allows it.
            }
        } else {
            CaptureStore.clear(c)
        }
    }

    /** Whether the user allowed notification access for this app in Android's settings. */
    fun accessGranted(c: Context): Boolean {
        val mine = component(c)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            val nm = c.getSystemService(NotificationManager::class.java) ?: return false
            return nm.isNotificationListenerAccessGranted(mine)
        }
        val flat = Settings.Secure.getString(c.contentResolver, "enabled_notification_listeners")
            ?: return false
        return flat.split(":").any { ComponentName.unflattenFromString(it) == mine }
    }
}
