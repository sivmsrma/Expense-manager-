package com.shivam.finzy.finzy

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.*
import android.os.BatteryManager
import java.text.SimpleDateFormat
import java.util.*
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

object FinzyWidgetRenderer {

    private fun resolveTypeface(fontStyle: String, bold: Boolean): Typeface {
        val style = if (bold) Typeface.BOLD else Typeface.NORMAL
        return when (fontStyle) {
            "mono" -> Typeface.create(Typeface.MONOSPACE, style)
            "rounded" -> Typeface.create("sans-serif-medium", style)
            "condensed" -> Typeface.create("sans-serif-condensed", style)
            else -> Typeface.create(Typeface.SANS_SERIF, style)
        }
    }

    private fun drawCardBackground(
        canvas: Canvas,
        w: Float,
        h: Float,
        themeStyle: String,
        opacity: Float,
        primary: Int,
        secondary: Int
    ) {
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val alpha = (opacity.coerceIn(0.25f, 1f) * 255).toInt()
        val rect = RectF(0f, 0f, w, h)
        val radius = 56f

        when (themeStyle) {
            "amoled" -> {
                paint.color = Color.argb(alpha, 10, 14, 23)
                canvas.drawRoundRect(rect, radius, radius, paint)
            }
            "light" -> {
                paint.color = Color.argb(alpha, 255, 255, 255)
                canvas.drawRoundRect(rect, radius, radius, paint)
            }
            "gradient" -> {
                paint.shader = LinearGradient(0f, 0f, w, h, primary, secondary, Shader.TileMode.CLAMP)
                paint.alpha = alpha
                canvas.drawRoundRect(rect, radius, radius, paint)
                paint.shader = null
            }
            else -> { // glass
                paint.color = Color.argb(alpha, 30, 41, 59)
                canvas.drawRoundRect(rect, radius, radius, paint)
                paint.style = Paint.Style.STROKE
                paint.strokeWidth = 3f
                paint.color = Color.argb(95, 255, 255, 255)
                canvas.drawRoundRect(RectF(2f, 2f, w - 2f, h - 2f), radius, radius, paint)
            }
        }
    }

    private fun isLightTheme(themeStyle: String): Boolean = themeStyle == "light"

    fun renderClockWidget(context: Context): Bitmap {
        val w = 720
        val h = 400
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val sp = NativePrefs.prefs(context)

        val face = sp.getString("clock_face_style", "s24_stack") ?: "s24_stack"
        val theme = sp.getString("widget_theme_style", "glass") ?: "glass"
        val font = sp.getString("font_style", "sans") ?: "sans"
        val opacity = sp.getFloat("widget_opacity", 0.88f)
        val primary = sp.getInt("primary_color_hex", 0xFFFF6B6B.toInt())
        val secondary = sp.getInt("secondary_color_hex", 0xFF9B51E0.toInt())
        val mask = sp.getBoolean("mask_widget_balance", false)

        drawCardBackground(canvas, w.toFloat(), h.toFloat(), theme, opacity, primary, secondary)

        val textColor = if (isLightTheme(theme)) 0xFF1E293B.toInt() else Color.WHITE
        val mutedColor = if (isLightTheme(theme)) 0xFF64748B.toInt() else Color.argb(190, 226, 232, 240)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val cal = Calendar.getInstance()
        val hourStr = SimpleDateFormat("HH", Locale.getDefault()).format(cal.time)
        val minStr = SimpleDateFormat("mm", Locale.getDefault()).format(cal.time)
        val dateStr = SimpleDateFormat("EEE, dd MMM", Locale.getDefault()).format(cal.time)

        when (face) {
            "analog_minimal" -> {
                val cx = w * 0.28f
                val cy = h / 2f
                val r = min(w, h) * 0.34f
                paint.style = Paint.Style.STROKE
                paint.strokeWidth = 8f
                paint.color = Color.argb(90, Color.red(primary), Color.green(primary), Color.blue(primary))
                canvas.drawCircle(cx, cy, r, paint)

                val hour = cal.get(Calendar.HOUR) % 12
                val minute = cal.get(Calendar.MINUTE)
                val hourAngle = Math.toRadians(((hour + minute / 60.0) * 30.0) - 90.0)
                val minAngle = Math.toRadians((minute * 6.0) - 90.0)

                paint.strokeCap = Paint.Cap.ROUND
                paint.color = textColor
                paint.strokeWidth = 10f
                canvas.drawLine(cx, cy, cx + (cos(hourAngle) * r * 0.52).toFloat(), cy + (sin(hourAngle) * r * 0.52).toFloat(), paint)
                paint.color = primary
                paint.strokeWidth = 7f
                canvas.drawLine(cx, cy, cx + (cos(minAngle) * r * 0.76).toFloat(), cy + (sin(minAngle) * r * 0.76).toFloat(), paint)

                paint.style = Paint.Style.FILL
                paint.color = textColor
                paint.typeface = resolveTypeface(font, true)
                paint.textSize = 44f
                canvas.drawText(dateStr, w * 0.52f, h * 0.44f, paint)
                paint.color = mutedColor
                paint.typeface = resolveTypeface(font, false)
                paint.textSize = 32f
                canvas.drawText("Finzy Clock", w * 0.52f, h * 0.62f, paint)
            }
            "flip_card" -> {
                val tilePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = if (isLightTheme(theme)) 0xFFF1F5F9.toInt() else Color.argb(170, 15, 23, 42)
                }
                canvas.drawRoundRect(RectF(64f, 64f, 336f, 290f), 34f, 34f, tilePaint)
                canvas.drawRoundRect(RectF(384f, 64f, 656f, 290f), 34f, 34f, tilePaint)
                paint.color = textColor
                paint.textAlign = Paint.Align.CENTER
                paint.typeface = resolveTypeface(font, true)
                paint.textSize = 132f
                canvas.drawText(hourStr, 200f, 224f, paint)
                canvas.drawText(minStr, 520f, 224f, paint)
                paint.textSize = 34f
                paint.color = mutedColor
                paint.typeface = resolveTypeface(font, false)
                canvas.drawText(dateStr, w / 2f, 352f, paint)
            }
            "finance_combo" -> {
                paint.color = textColor
                paint.typeface = resolveTypeface(font, true)
                paint.textSize = 104f
                canvas.drawText("$hourStr:$minStr", 54f, 154f, paint)
                paint.color = mutedColor
                paint.typeface = resolveTypeface(font, false)
                paint.textSize = 32f
                canvas.drawText(dateStr, 58f, 204f, paint)

                val bal = if (mask) "••••" else (sp.getString("balance_text", "₹0") ?: "₹0")
                val safe = if (mask) "••••" else (sp.getString("safe_spend_text", null) ?: "N/A")
                paint.color = primary
                paint.typeface = resolveTypeface(font, true)
                paint.textSize = 38f
                canvas.drawText("Bal: $bal", 58f, 292f, paint)
                paint.color = mutedColor
                paint.typeface = resolveTypeface(font, false)
                paint.textSize = 28f
                canvas.drawText("Safe today: $safe", 58f, 338f, paint)
            }
            else -> { // s24_stack
                paint.color = primary
                canvas.drawRoundRect(RectF(56f, 68f, 72f, 330f), 8f, 8f, paint)
                paint.color = textColor
                paint.typeface = resolveTypeface(font, true)
                paint.textSize = 130f
                canvas.drawText(hourStr, 108f, 174f, paint)
                paint.color = if (theme == "gradient") Color.WHITE else primary
                canvas.drawText(minStr, 108f, 304f, paint)
                paint.color = mutedColor
                paint.typeface = resolveTypeface(font, false)
                paint.textSize = 38f
                canvas.drawText(dateStr, 360f, 180f, paint)
                paint.textSize = 28f
                canvas.drawText("Finzy S24", 360f, 232f, paint)
            }
        }
        return bmp
    }

    fun renderFinanceWidget(context: Context): Bitmap {
        val w = 840
        val h = 380
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val sp = NativePrefs.prefs(context)

        val theme = sp.getString("widget_theme_style", "glass") ?: "glass"
        val font = sp.getString("font_style", "sans") ?: "sans"
        val opacity = sp.getFloat("widget_opacity", 0.88f)
        val primary = sp.getInt("primary_color_hex", 0xFFFF6B6B.toInt())
        val secondary = sp.getInt("secondary_color_hex", 0xFF9B51E0.toInt())
        val mask = sp.getBoolean("mask_widget_balance", false)

        drawCardBackground(canvas, w.toFloat(), h.toFloat(), theme, opacity, primary, secondary)

        val textColor = if (isLightTheme(theme)) 0xFF1E293B.toInt() else Color.WHITE
        val mutedColor = if (isLightTheme(theme)) 0xFF64748B.toInt() else Color.argb(195, 226, 232, 240)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)

        val balance = if (mask) "••••" else (sp.getString("balance_text", "₹0") ?: "₹0")
        val spent = if (mask) "••••" else (sp.getString("today_spent_text", "₹0") ?: "₹0")
        val safe = if (mask) "••••" else (sp.getString("safe_spend_text", "N/A") ?: "N/A")

        paint.color = mutedColor
        paint.typeface = resolveTypeface(font, false)
        paint.textSize = 30f
        canvas.drawText("Total Balance", 52f, 82f, paint)

        paint.color = textColor
        paint.typeface = resolveTypeface(font, true)
        paint.textSize = 72f
        canvas.drawText(balance, 52f, 168f, paint)

        paint.color = mutedColor
        paint.typeface = resolveTypeface(font, false)
        paint.textSize = 30f
        canvas.drawText("Today Spent: $spent   •   Safe: $safe", 52f, 250f, paint)

        paint.color = primary
        paint.typeface = resolveTypeface(font, true)
        paint.textSize = 32f
        canvas.drawText("+ Tap to Quick Add Expense", 52f, 326f, paint)
        return bmp
    }

    fun renderCountdownWidget(context: Context): Bitmap {
        val w = 720
        val h = 380
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val sp = NativePrefs.prefs(context)

        val theme = sp.getString("widget_theme_style", "glass") ?: "glass"
        val font = sp.getString("font_style", "sans") ?: "sans"
        val opacity = sp.getFloat("widget_opacity", 0.88f)
        val primary = sp.getInt("primary_color_hex", 0xFFFF6B6B.toInt())
        val secondary = sp.getInt("secondary_color_hex", 0xFF9B51E0.toInt())
        val label = sp.getString("countdown_label", "Savings Target") ?: "Savings Target"
        val days = sp.getInt("countdown_days", 30)

        drawCardBackground(canvas, w.toFloat(), h.toFloat(), theme, opacity, primary, secondary)

        val batIntent = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = batIntent?.getIntExtra(BatteryManager.EXTRA_LEVEL, 85) ?: 85
        val scale = batIntent?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val batPct = if (scale > 0) (level * 100) / scale else 85

        val cx = 175f
        val cy = h / 2f
        val r = 112f
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = 20f
        paint.color = Color.argb(55, 255, 255, 255)
        canvas.drawCircle(cx, cy, r, paint)

        paint.strokeCap = Paint.Cap.ROUND
        paint.shader = SweepGradient(cx, cy, primary, secondary)
        canvas.drawArc(RectF(cx - r, cy - r, cx + r, cy + r), -90f, 360f * (batPct / 100f), false, paint)
        paint.shader = null
        paint.style = Paint.Style.FILL

        val textColor = if (isLightTheme(theme)) 0xFF1E293B.toInt() else Color.WHITE
        val mutedColor = if (isLightTheme(theme)) 0xFF64748B.toInt() else Color.argb(190, 226, 232, 240)

        paint.color = textColor
        paint.textAlign = Paint.Align.CENTER
        paint.typeface = resolveTypeface(font, true)
        paint.textSize = 46f
        canvas.drawText("$batPct%", cx, cy + 16f, paint)

        paint.textAlign = Paint.Align.LEFT
        paint.textSize = 36f
        canvas.drawText(label, 336f, 140f, paint)
        paint.color = primary
        paint.textSize = 62f
        canvas.drawText("${days}d left", 336f, 222f, paint)
        paint.color = mutedColor
        paint.typeface = resolveTypeface(font, false)
        paint.textSize = 26f
        canvas.drawText("Battery & Goal Ring", 336f, 278f, paint)

        return bmp
    }
}
