package com.earlyjobs.ejrecruit

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.PhoneStateListener
import android.telephony.TelephonyCallback
import android.telephony.TelephonyManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

/**
 * After the recruiter hangs up in the phone app, bring Hotline forward again.
 * The dialer is still ACTION_DIAL. This only watches call state.
 */
object CallReturnWatcher {
    private const val CHANNEL_ID = "hotline_call_return"
    private const val NOTIFICATION_ID = 4108

    var sawOffHook: Boolean = false
        private set

    var onHangup: ((Long, Long) -> Unit)? = null

    private var armed = false
    private var offHookAt: Long = 0
    private var callback: TelephonyCallback? = null
    private var listener: PhoneStateListener? = null

    fun arm(context: Context) {
        if (ContextCompat.checkSelfPermission(context, android.Manifest.permission.READ_PHONE_STATE)
            != PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        disarm(context)
        armed = true
        sawOffHook = false
        val appContext = context.applicationContext
        val telephony = appContext.getSystemService(TelephonyManager::class.java) ?: return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val watch = WatchCallback(appContext)
                callback = watch
                telephony.registerTelephonyCallback(appContext.mainExecutor, watch)
            } else {
                @Suppress("DEPRECATION")
                val watch = object : PhoneStateListener() {
                    override fun onCallStateChanged(state: Int, phoneNumber: String?) {
                        onState(appContext, state)
                    }
                }
                listener = watch
                @Suppress("DEPRECATION")
                telephony.listen(watch, PhoneStateListener.LISTEN_CALL_STATE)
            }
        } catch (_: SecurityException) {
            disarm(context)
        }
    }

    fun disarm(context: Context) {
        val telephony = context.applicationContext.getSystemService(TelephonyManager::class.java)
        if (telephony != null) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                callback?.let { telephony.unregisterTelephonyCallback(it) }
            } else if (listener != null) {
                @Suppress("DEPRECATION")
                telephony.listen(listener, PhoneStateListener.LISTEN_NONE)
            }
        }
        callback = null
        listener = null
        armed = false
        sawOffHook = false
        offHookAt = 0
    }

    fun cancelNotification(context: Context) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        manager.cancel(NOTIFICATION_ID)
    }

    private fun onState(context: Context, state: Int) {
        if (!armed) return
        when (state) {
            TelephonyManager.CALL_STATE_OFFHOOK -> {
                sawOffHook = true
                if (offHookAt == 0L) offHookAt = System.currentTimeMillis()
            }
            TelephonyManager.CALL_STATE_IDLE -> {
                if (!sawOffHook) return
                val started = offHookAt
                val ended = System.currentTimeMillis()
                sawOffHook = false
                armed = false
                context.mainExecutor.execute {
                    disarm(context)
                    bringToFront(context, started, ended)
                }
            }
        }
    }

    private fun bringToFront(context: Context, offHookAt: Long, idleAt: Long) {
        try {
            onHangup?.invoke(offHookAt, idleAt)
        } catch (_: Exception) {
        }
        val launch = Intent(context, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
            )
        }
        val pending = PendingIntent.getActivity(
            context,
            NOTIFICATION_ID,
            launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Call return",
                NotificationManager.IMPORTANCE_HIGH,
            )
            manager.createNotificationChannel(channel)
        }
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_menu_call)
            .setContentTitle("Call ended")
            .setContentText("Log the outcome in GigKaro Recruit")
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setAutoCancel(true)
            .setContentIntent(pending)
            .setFullScreenIntent(pending, true)
            .build()
        manager.notify(NOTIFICATION_ID, notification)
        try {
            context.startActivity(launch)
        } catch (_: Exception) {
            // The full-screen notification is the fallback when a background
            // start is blocked.
        }
    }

    @androidx.annotation.RequiresApi(Build.VERSION_CODES.S)
    private class WatchCallback(
        private val context: Context,
    ) : TelephonyCallback(), TelephonyCallback.CallStateListener {
        override fun onCallStateChanged(state: Int) {
            onState(context, state)
        }
    }
}
