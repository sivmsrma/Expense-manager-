package com.shivam.finzy.finzy

import android.app.admin.DeviceAdminReceiver
import android.app.admin.DevicePolicyManager
import android.content.Context
import android.content.Intent
import java.text.SimpleDateFormat
import java.util.*

class FinzyDeviceAdminReceiver : DeviceAdminReceiver() {
    override fun onPasswordFailed(context: Context, intent: Intent) {
        super.onPasswordFailed(context, intent)
        val sp = NativePrefs.prefs(context)
        if (!sp.getBoolean("device_admin_monitor_enabled", false)) return

        val dpm = context.getSystemService(Context.DEVICE_POLICY_SERVICE) as? DevicePolicyManager
        val failedCount = dpm?.currentFailedPasswordAttempts ?: 1
        val threshold = sp.getInt("failed_pin_threshold", 5).coerceAtLeast(1)

        if (failedCount >= threshold) {
            val iso = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US).format(Date())
            NativePrefs.appendDeviceLockAlert(context, failedCount, iso)
        }
    }
}
