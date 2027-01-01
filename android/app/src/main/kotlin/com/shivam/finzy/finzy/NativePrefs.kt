package com.shivam.finzy.finzy

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject

object NativePrefs {
    private const val PREFS_NAME = "finzy_native_prefs"

    fun prefs(context: Context): SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun saveConfigMap(context: Context, args: Map<*, *>) {
        val editor = prefs(context).edit()
        (args["wallpaper_mode"] as? String)?.let { editor.putString("wallpaper_mode", it) }
        if (args.containsKey("wallpaper_source_path")) {
            editor.putString("wallpaper_source_path", args["wallpaper_source_path"] as? String)
        }
        (args["primary_color_hex"] as? Number)?.let { editor.putInt("primary_color_hex", it.toInt()) }
        (args["secondary_color_hex"] as? Number)?.let { editor.putInt("secondary_color_hex", it.toInt()) }
        (args["parallax_enabled"] as? Boolean)?.let { editor.putBoolean("parallax_enabled", it) }
        (args["double_tap_cycle_enabled"] as? Boolean)?.let { editor.putBoolean("double_tap_cycle_enabled", it) }
        (args["show_finance_overlay"] as? Boolean)?.let { editor.putBoolean("show_finance_overlay", it) }
        (args["hide_balance_on_lock"] as? Boolean)?.let { editor.putBoolean("hide_balance_on_lock", it) }
        (args["auto_rotate_hours"] as? Number)?.let { editor.putInt("auto_rotate_hours", it.toInt()) }

        (args["charging_animation_enabled"] as? Boolean)?.let { editor.putBoolean("charging_animation_enabled", it) }
        (args["charging_fullscreen_overlay"] as? Boolean)?.let { editor.putBoolean("charging_fullscreen_overlay", it) }
        (args["charging_style"] as? String)?.let { editor.putString("charging_style", it) }
        (args["charging_display_seconds"] as? Number)?.let { editor.putInt("charging_display_seconds", it.toInt()) }

        (args["clock_face_style"] as? String)?.let { editor.putString("clock_face_style", it) }
        (args["widget_shape"] as? String)?.let { editor.putString("widget_shape", it) }
        (args["widget_size_preset"] as? String)?.let { editor.putString("widget_size_preset", it) }
        (args["widget_theme_style"] as? String)?.let { editor.putString("widget_theme_style", it) }
        (args["font_style"] as? String)?.let { editor.putString("font_style", it) }
        (args["widget_opacity"] as? Number)?.let { editor.putFloat("widget_opacity", it.toFloat()) }
        (args["widget_border_width"] as? Number)?.let { editor.putFloat("widget_border_width", it.toFloat()) }
        (args["widget_shadow_enabled"] as? Boolean)?.let { editor.putBoolean("widget_shadow_enabled", it) }
        (args["widget_text_scale"] as? Number)?.let { editor.putFloat("widget_text_scale", it.toFloat()) }
        (args["use_24h_clock"] as? Boolean)?.let { editor.putBoolean("use_24h_clock", it) }
        (args["show_date_on_widget"] as? Boolean)?.let { editor.putBoolean("show_date_on_widget", it) }
        (args["mask_widget_balance"] as? Boolean)?.let { editor.putBoolean("mask_widget_balance", it) }
        (args["music_widget_style"] as? String)?.let { editor.putString("music_widget_style", it) }
        (args["custom_quote"] as? String)?.let { editor.putString("custom_quote", it) }
        (args["countdown_label"] as? String)?.let { editor.putString("countdown_label", it) }
        (args["countdown_days"] as? Number)?.let { editor.putInt("countdown_days", it.toInt()) }

        (args["active_icon_key"] as? String)?.let { editor.putString("active_icon_key", it) }
        (args["haptics_enabled"] as? Boolean)?.let { editor.putBoolean("haptics_enabled", it) }
        (args["intruder_selfie_enabled"] as? Boolean)?.let { editor.putBoolean("intruder_selfie_enabled", it) }
        (args["failed_pin_threshold"] as? Number)?.let { editor.putInt("failed_pin_threshold", it.toInt()) }
        (args["device_admin_monitor_enabled"] as? Boolean)?.let { editor.putBoolean("device_admin_monitor_enabled", it) }

        (args["balance_text"] as? String)?.let { editor.putString("balance_text", it) }
        (args["today_spent_text"] as? String)?.let { editor.putString("today_spent_text", it) }
        (args["safe_spend_text"] as? String)?.let { editor.putString("safe_spend_text", it) }
        editor.apply()
    }

    fun saveMediaState(context: Context, title: String, artist: String, isPlaying: Boolean) {
        prefs(context).edit()
            .putString("media_title", title)
            .putString("media_artist", artist)
            .putBoolean("media_playing", isPlaying)
            .apply()
    }

    fun appendDeviceLockAlert(context: Context, attempts: Int, timestampIso: String) {
        val sp = prefs(context)
        val raw = sp.getString("pending_device_lock_alerts", "[]") ?: "[]"
        val arr = try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
        val obj = JSONObject().apply {
            put("attempts", attempts)
            put("captured_at", timestampIso)
        }
        arr.put(obj)
        sp.edit().putString("pending_device_lock_alerts", arr.toString()).apply()
    }

    fun consumeDeviceLockAlerts(context: Context): List<Map<String, Any>> {
        val sp = prefs(context)
        val raw = sp.getString("pending_device_lock_alerts", "[]") ?: "[]"
        sp.edit().remove("pending_device_lock_alerts").apply()
        val result = mutableListOf<Map<String, Any>>()
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val obj = arr.getJSONObject(i)
                result.add(
                    mapOf(
                        "attempts" to obj.optInt("attempts", 5),
                        "captured_at" to obj.optString("captured_at", "")
                    )
                )
            }
        } catch (_: Exception) {
        }
        return result
    }
}
