package com.shivam.finzy.finzy

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Settings

class ChargingPowerReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_POWER_CONNECTED) return
        val sp = NativePrefs.prefs(context)
        if (!sp.getBoolean("charging_animation_enabled", true)) return
        if (!sp.getBoolean("charging_fullscreen_overlay", false)) return
        if (!Settings.canDrawOverlays(context)) return

        val launch = Intent(context, ChargingOverlayActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        try {
            context.startActivity(launch)
        } catch (_: Exception) {}
    }
}
