package com.shivam.finzy.finzy

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.*
import android.os.BatteryManager
import android.os.Environment
import android.os.StatFs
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

    private fun buildShapePath(w: Float, h: Float, shape: String, pad: Float = 8f): Path {
        val path = Path()
        val rect = RectF(pad, pad, w - pad, h - pad)
        when (shape) {
            "pill" -> {
                val r = min(rect.width(), rect.height()) / 2f
                path.addRoundRect(rect, r, r, Path.Direction.CW)
            }
            "circle" -> {
                val side = min(rect.width(), rect.height()) / 2f
                path.addCircle(w / 2f, h / 2f, side, Path.Direction.CW)
            }
            "scallop" -> {
                // Google Pixel 12-petal Material You scalloped shape
                val cx = w / 2f
                val cy = h / 2f
                val baseR = min(rect.width(), rect.height()) * 0.44f
                val amp = baseR * 0.09f
                val steps = 120
                for (i in 0..steps) {
                    val theta = (i.toDouble() / steps) * 2.0 * Math.PI
                    val r = baseR + amp * cos(12.0 * theta).toFloat()
                    val x = cx + r * cos(theta).toFloat()
                    val y = cy + r * sin(theta).toFloat()
                    if (i == 0) path.moveTo(x, y) else path.lineTo(x, y)
                }
                path.close()
            }
            "clover" -> {
                // Google Pixel 4-lobed clover shape
                val cx = w / 2f
                val cy = h / 2f
                val rx = rect.width() * 0.45f
                val ry = rect.height() * 0.45f
                val steps = 120
                for (i in 0..steps) {
                    val t = (i.toDouble() / steps) * 2.0 * Math.PI
                    val mod = 0.88f + 0.12f * cos(4.0 * t).toFloat()
                    val x = cx + rx * mod * cos(t).toFloat()
                    val y = cy + ry * mod * sin(t).toFloat()
                    if (i == 0) path.moveTo(x, y) else path.lineTo(x, y)
                }
                path.close()
            }
            else -> path.addRoundRect(rect, 56f, 56f, Path.Direction.CW)
        }
        return path
    }

    private fun drawCardSurface(
        canvas: Canvas,
        w: Float,
        h: Float,
        shape: String,
        themeStyle: String,
        opacity: Float,
        borderWidth: Float,
        shadowEnabled: Boolean,
        primary: Int,
        secondary: Int
    ) {
        val path = buildShapePath(w, h, shape, pad = if (shadowEnabled) 10f else 4f)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val alpha = (opacity.coerceIn(0.25f, 1f) * 255).toInt()

        if (shadowEnabled) {
            paint.setShadowLayer(10f, 0f, 4f, Color.argb(70, 0, 0, 0))
        }

        when (themeStyle) {
            "amoled" -> {
                paint.color = Color.argb(alpha, 10, 14, 23)
                canvas.drawPath(path, paint)
            }
            "light" -> {
                paint.color = Color.argb(alpha, 255, 255, 255)
                canvas.drawPath(path, paint)
            }
            "pixel_pastel" -> {
                val r = (Color.red(primary) + 255 * 2) / 3
                val g = (Color.green(primary) + 255 * 2) / 3
                val b = (Color.blue(primary) + 255 * 2) / 3
                paint.color = Color.argb(alpha, r, g, b)
                canvas.drawPath(path, paint)
            }
            "gradient" -> {
                paint.shader = LinearGradient(0f, 0f, w, h, primary, secondary, Shader.TileMode.CLAMP)
                paint.alpha = alpha
                canvas.drawPath(path, paint)
                paint.shader = null
            }
            else -> {
                paint.color = Color.argb(alpha, 30, 41, 59)
                canvas.drawPath(path, paint)
            }
        }
        paint.clearShadowLayer()

        if (borderWidth > 0f) {
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = borderWidth * 2f
            paint.color = if (themeStyle == "light" || themeStyle == "pixel_pastel") {
                Color.argb(90, Color.red(primary), Color.green(primary), Color.blue(primary))
            } else {
                Color.argb(115, 255, 255, 255)
            }
            canvas.drawPath(path, paint)
        }
    }

    private fun isLightTheme(themeStyle: String): Boolean =
        themeStyle == "light" || themeStyle == "pixel_pastel"

    fun renderClockWidget(context: Context): Bitmap {
        val sp = NativePrefs.prefs(context)
        val shape = sp.getString("widget_shape", "squircle") ?: "squircle"
        val isSquare = shape == "circle" || shape == "scallop" || shape == "clover"
        val w = if (isSquare) 520 else 720
        val h = if (isSquare) 520 else 400
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)

        val face = sp.getString("clock_face_style", "s24_stack") ?: "s24_stack"
        val theme = sp.getString("widget_theme_style", "glass") ?: "glass"
        val font = sp.getString("font_style", "sans") ?: "sans"
        val opacity = sp.getFloat("widget_opacity", 0.90f)
        val borderW = sp.getFloat("widget_border_width", 1.5f)
        val shadow = sp.getBoolean("widget_shadow_enabled", true)
        val scale = sp.getFloat("widget_text_scale", 1.0f).coerceIn(0.8f, 1.3f)
        val use24 = sp.getBoolean("use_24h_clock", false)
        val showDate = sp.getBoolean("show_date_on_widget", true)
        val primary = sp.getInt("primary_color_hex", 0xFFFF6B6B.toInt())
        val secondary = sp.getInt("secondary_color_hex", 0xFF9B51E0.toInt())
        val mask = sp.getBoolean("mask_widget_balance", false)

        drawCardSurface(canvas, w.toFloat(), h.toFloat(), shape, theme, opacity, borderW, shadow, primary, secondary)

        val textColor = if (isLightTheme(theme)) 0xFF1E293B.toInt() else Color.WHITE
        val mutedColor = if (isLightTheme(theme)) 0xFF475569.toInt() else Color.argb(195, 226, 232, 240)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val cal = Calendar.getInstance()
        val hourFmt = if (use24) "HH" else "hh"
        val hourStr = SimpleDateFormat(hourFmt, Locale.getDefault()).format(cal.time)
        val minStr = SimpleDateFormat("mm", Locale.getDefault()).format(cal.time)
        val dateStr = SimpleDateFormat("EEE, dd MMM", Locale.getDefault()).format(cal.time)

        when (face) {
            "analog_minimal", "pixel_scallop", "pixel_clover" -> {
                val cx = if (isSquare) w / 2f else w * 0.28f
                val cy = h / 2f
                val r = min(w, h) * (if (isSquare) 0.32f else 0.34f)
                paint.style = Paint.Style.STROKE
                paint.strokeWidth = 8f
                paint.color = Color.argb(95, Color.red(primary), Color.green(primary), Color.blue(primary))
                canvas.drawCircle(cx, cy, r, paint)

                // Pixel 12-hour dots
                paint.style = Paint.Style.FILL
                for (i in 0 until 12) {
                    val a = Math.toRadians((i * 30.0) - 90.0)
                    paint.color = if (i % 3 == 0) primary else mutedColor
                    canvas.drawCircle(cx + (cos(a) * r * 0.85).toFloat(), cy + (sin(a) * r * 0.85).toFloat(), if (i % 3 == 0) 5f else 3f, paint)
                }

                val hour = cal.get(Calendar.HOUR) % 12
                val minute = cal.get(Calendar.MINUTE)
                val hourAngle = Math.toRadians(((hour + minute / 60.0) * 30.0) - 90.0)
                val minAngle = Math.toRadians((minute * 6.0) - 90.0)

                paint.strokeCap = Paint.Cap.ROUND
                paint.style = Paint.Style.STROKE
                paint.color = textColor
                paint.strokeWidth = 11f
                canvas.drawLine(cx, cy, cx + (cos(hourAngle) * r * 0.50).toFloat(), cy + (sin(hourAngle) * r * 0.50).toFloat(), paint)
                paint.color = primary
                paint.strokeWidth = 7f
                canvas.drawLine(cx, cy, cx + (cos(minAngle) * r * 0.74).toFloat(), cy + (sin(minAngle) * r * 0.74).toFloat(), paint)

                if (!isSquare && showDate) {
                    paint.style = Paint.Style.FILL
                    paint.color = textColor
                    paint.typeface = resolveTypeface(font, true)
                    paint.textSize = 42f * scale
                    canvas.drawText(dateStr, w * 0.52f, h * 0.45f, paint)
                    paint.color = mutedColor
                    paint.typeface = resolveTypeface(font, false)
                    paint.textSize = 30f * scale
                    canvas.drawText("Pixel Dial", w * 0.52f, h * 0.62f, paint)
                }
            }
            "flip_card" -> {
                val tilePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = if (isLightTheme(theme)) 0xFFF1F5F9.toInt() else Color.argb(170, 15, 23, 42)
                }
                val padX = w * 0.08f
                val gap = w * 0.04f
                val tileW = (w - padX * 2f - gap) / 2f
                canvas.drawRoundRect(RectF(padX, 68f, padX + tileW, h - 108f), 34f, 34f, tilePaint)
                canvas.drawRoundRect(RectF(padX + tileW + gap, 68f, w - padX, h - 108f), 34f, 34f, tilePaint)
                paint.color = textColor
                paint.textAlign = Paint.Align.CENTER
                paint.typeface = resolveTypeface(font, true)
                paint.textSize = 112f * scale
                canvas.drawText(hourStr, padX + tileW / 2f, h * 0.54f, paint)
                canvas.drawText(minStr, padX + tileW + gap + tileW / 2f, h * 0.54f, paint)
                if (showDate) {
                    paint.textSize = 32f * scale
                    paint.color = mutedColor
                    paint.typeface = resolveTypeface(font, false)
                    canvas.drawText(dateStr, w / 2f, h - 42f, paint)
                }
            }
            "finance_combo" -> {
                paint.color = textColor
                paint.typeface = resolveTypeface(font, true)
                paint.textSize = 96f * scale
                canvas.drawText("$hourStr:$minStr", 54f, 150f, paint)
                if (showDate) {
                    paint.color = mutedColor
                    paint.typeface = resolveTypeface(font, false)
                    paint.textSize = 30f * scale
                    canvas.drawText(dateStr, 58f, 198f, paint)
                }
                val bal = if (mask) "••••" else (sp.getString("balance_text", "₹0") ?: "₹0")
                val safe = if (mask) "••••" else (sp.getString("safe_spend_text", null) ?: "N/A")
                paint.color = primary
                paint.typeface = resolveTypeface(font, true)
                paint.textSize = 36f * scale
                canvas.drawText("Bal: $bal", 58f, h - 98f, paint)
                paint.color = mutedColor
                paint.typeface = resolveTypeface(font, false)
                paint.textSize = 26f * scale
                canvas.drawText("Safe today: $safe", 58f, h - 52f, paint)
            }
            else -> { // s24_stack
                paint.color = primary
                canvas.drawRoundRect(RectF(56f, 68f, 72f, h - 68f), 8f, 8f, paint)
                paint.color = textColor
                paint.typeface = resolveTypeface(font, true)
                paint.textSize = 122f * scale
                canvas.drawText(hourStr, 108f, h * 0.44f, paint)
                paint.color = if (theme == "gradient") Color.WHITE else primary
                canvas.drawText(minStr, 108f, h * 0.77f, paint)
                if (!isSquare && showDate) {
                    paint.color = mutedColor
                    paint.typeface = resolveTypeface(font, false)
                    paint.textSize = 36f * scale
                    canvas.drawText(dateStr, 360f, h * 0.46f, paint)
                    paint.textSize = 26f * scale
                    canvas.drawText("Finzy S24", 360f, h * 0.59f, paint)
                }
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

        val shape = sp.getString("widget_shape", "squircle") ?: "squircle"
        val theme = sp.getString("widget_theme_style", "glass") ?: "glass"
        val font = sp.getString("font_style", "sans") ?: "sans"
        val opacity = sp.getFloat("widget_opacity", 0.90f)
        val borderW = sp.getFloat("widget_border_width", 1.5f)
        val shadow = sp.getBoolean("widget_shadow_enabled", true)
        val scale = sp.getFloat("widget_text_scale", 1.0f).coerceIn(0.8f, 1.3f)
        val primary = sp.getInt("primary_color_hex", 0xFFFF6B6B.toInt())
        val secondary = sp.getInt("secondary_color_hex", 0xFF9B51E0.toInt())
        val mask = sp.getBoolean("mask_widget_balance", false)

        drawCardSurface(canvas, w.toFloat(), h.toFloat(), if (shape == "circle") "squircle" else shape, theme, opacity, borderW, shadow, primary, secondary)

        val textColor = if (isLightTheme(theme)) 0xFF1E293B.toInt() else Color.WHITE
        val mutedColor = if (isLightTheme(theme)) 0xFF475569.toInt() else Color.argb(195, 226, 232, 240)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)

        val balance = if (mask) "••••" else (sp.getString("balance_text", "₹0") ?: "₹0")
        val spent = if (mask) "••••" else (sp.getString("today_spent_text", "₹0") ?: "₹0")
        val safe = if (mask) "••••" else (sp.getString("safe_spend_text", "N/A") ?: "N/A")

        paint.color = mutedColor
        paint.typeface = resolveTypeface(font, false)
        paint.textSize = 28f * scale
        canvas.drawText("Total Balance", 52f, 82f, paint)

        paint.color = textColor
        paint.typeface = resolveTypeface(font, true)
        paint.textSize = 68f * scale
        canvas.drawText(balance, 52f, 168f, paint)

        paint.color = mutedColor
        paint.typeface = resolveTypeface(font, false)
        paint.textSize = 28f * scale
        canvas.drawText("Today Spent: $spent   •   Safe: $safe", 52f, 250f, paint)

        paint.color = if (theme == "gradient") Color.WHITE else primary
        paint.typeface = resolveTypeface(font, true)
        paint.textSize = 30f * scale
        canvas.drawText("+ Tap to Quick Add Expense", 52f, 326f, paint)
        return bmp
    }

    fun renderCountdownWidget(context: Context): Bitmap {
        val w = 720
        val h = 380
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val sp = NativePrefs.prefs(context)

        val shape = sp.getString("widget_shape", "squircle") ?: "squircle"
        val theme = sp.getString("widget_theme_style", "glass") ?: "glass"
        val font = sp.getString("font_style", "sans") ?: "sans"
        val opacity = sp.getFloat("widget_opacity", 0.90f)
        val borderW = sp.getFloat("widget_border_width", 1.5f)
        val shadow = sp.getBoolean("widget_shadow_enabled", true)
        val scale = sp.getFloat("widget_text_scale", 1.0f).coerceIn(0.8f, 1.3f)
        val primary = sp.getInt("primary_color_hex", 0xFFFF6B6B.toInt())
        val secondary = sp.getInt("secondary_color_hex", 0xFF9B51E0.toInt())
        val label = sp.getString("countdown_label", "Savings Target") ?: "Savings Target"
        val days = sp.getInt("countdown_days", 30)

        drawCardSurface(canvas, w.toFloat(), h.toFloat(), if (shape == "circle") "squircle" else shape, theme, opacity, borderW, shadow, primary, secondary)

        val batIntent = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = batIntent?.getIntExtra(BatteryManager.EXTRA_LEVEL, 85) ?: 85
        val batScale = batIntent?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val batPct = if (batScale > 0) (level * 100) / batScale else 85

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
        val mutedColor = if (isLightTheme(theme)) 0xFF475569.toInt() else Color.argb(190, 226, 232, 240)

        paint.color = textColor
        paint.textAlign = Paint.Align.CENTER
        paint.typeface = resolveTypeface(font, true)
        paint.textSize = 44f * scale
        canvas.drawText("$batPct%", cx, cy + 16f, paint)

        paint.textAlign = Paint.Align.LEFT
        paint.textSize = 34f * scale
        canvas.drawText(label, 336f, 140f, paint)
        paint.color = if (theme == "gradient") Color.WHITE else primary
        paint.textSize = 58f * scale
        canvas.drawText("${days}d left", 336f, 222f, paint)
        paint.color = mutedColor
        paint.typeface = resolveTypeface(font, false)
        paint.textSize = 25f * scale
        canvas.drawText("Battery & Goal Ring", 336f, 278f, paint)
        return bmp
    }

    fun renderMusicWidget(context: Context): Bitmap {
        val w = 840
        val h = 380
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val sp = NativePrefs.prefs(context)

        val shape = sp.getString("widget_shape", "pill") ?: "pill"
        val theme = sp.getString("widget_theme_style", "glass") ?: "glass"
        val style = sp.getString("music_widget_style", "pixel_wave") ?: "pixel_wave"
        val font = sp.getString("font_style", "sans") ?: "sans"
        val opacity = sp.getFloat("widget_opacity", 0.90f)
        val borderW = sp.getFloat("widget_border_width", 1.5f)
        val shadow = sp.getBoolean("widget_shadow_enabled", true)
        val primary = sp.getInt("primary_color_hex", 0xFFFF6B6B.toInt())
        val secondary = sp.getInt("secondary_color_hex", 0xFF9B51E0.toInt())

        val title = sp.getString("media_title", "Nothing Playing") ?: "Nothing Playing"
        val artist = sp.getString("media_artist", "Tap Play to control music") ?: "Tap Play to control music"
        val isPlaying = sp.getBoolean("media_playing", false)

        drawCardSurface(canvas, w.toFloat(), h.toFloat(), if (shape == "circle") "pill" else shape, theme, opacity, borderW, shadow, primary, secondary)

        val textColor = if (isLightTheme(theme)) 0xFF1E293B.toInt() else Color.WHITE
        val mutedColor = if (isLightTheme(theme)) 0xFF475569.toInt() else Color.argb(195, 226, 232, 240)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)

        // Disc / Wave artwork badge on left
        val discX = 136f
        val discY = h / 2f
        paint.shader = LinearGradient(40f, 60f, 220f, 280f, primary, secondary, Shader.TileMode.CLAMP)
        if (style == "vinyl_card") {
            canvas.drawCircle(discX, discY, 92f, paint)
            paint.shader = null
            paint.color = Color.argb(200, 15, 23, 42)
            canvas.drawCircle(discX, discY, 26f, paint)
        } else {
            canvas.drawRoundRect(RectF(48f, 96f, 224f, 272f), 40f, 40f, paint)
            paint.shader = null
            paint.color = Color.WHITE
            paint.textAlign = Paint.Align.CENTER
            paint.textSize = 64f
            canvas.drawText("♫", discX, discY + 22f, paint)
        }

        // Track & artist
        paint.textAlign = Paint.Align.LEFT
        paint.color = textColor
        paint.typeface = resolveTypeface(font, true)
        paint.textSize = 40f
        val shortTitle = if (title.length > 22) "${title.take(22)}…" else title
        canvas.drawText(shortTitle, 260f, 134f, paint)

        paint.color = mutedColor
        paint.typeface = resolveTypeface(font, false)
        paint.textSize = 28f
        val shortArtist = if (artist.length > 28) "${artist.take(28)}…" else artist
        canvas.drawText(shortArtist, 260f, 182f, paint)

        // Equalizer / Wave line + Play/Prev/Next controls hint
        paint.color = if (theme == "gradient") Color.WHITE else primary
        paint.typeface = resolveTypeface(font, true)
        paint.textSize = 42f
        val playIcon = if (isPlaying) "⏸" else "▶"
        canvas.drawText("⏮     $playIcon     ⏭", 360f, 294f, paint)
        return bmp
    }

    fun renderUtilityWidget(context: Context): Bitmap {
        val w = 840
        val h = 380
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val sp = NativePrefs.prefs(context)

        val shape = sp.getString("widget_shape", "squircle") ?: "squircle"
        val theme = sp.getString("widget_theme_style", "glass") ?: "glass"
        val font = sp.getString("font_style", "sans") ?: "sans"
        val opacity = sp.getFloat("widget_opacity", 0.90f)
        val borderW = sp.getFloat("widget_border_width", 1.5f)
        val shadow = sp.getBoolean("widget_shadow_enabled", true)
        val primary = sp.getInt("primary_color_hex", 0xFFFF6B6B.toInt())
        val secondary = sp.getInt("secondary_color_hex", 0xFF9B51E0.toInt())
        val quote = sp.getString("custom_quote", "Stay consistent, build wealth.") ?: "Stay consistent, build wealth."

        drawCardSurface(canvas, w.toFloat(), h.toFloat(), if (shape == "circle") "squircle" else shape, theme, opacity, borderW, shadow, primary, secondary)

        val am = context.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
        val memInfo = ActivityManager.MemoryInfo()
        am?.getMemoryInfo(memInfo)
        val ramFreeGb = memInfo.availMem / (1024.0 * 1024.0 * 1024.0)

        val stat = StatFs(Environment.getDataDirectory().path)
        val storageFreeGb = (stat.availableBlocksLong * stat.blockSizeLong) / (1024.0 * 1024.0 * 1024.0)

        val batIntent = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = batIntent?.getIntExtra(BatteryManager.EXTRA_LEVEL, 85) ?: 85
        val batScale = batIntent?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val batPct = if (batScale > 0) (level * 100) / batScale else 85

        val textColor = if (isLightTheme(theme)) 0xFF1E293B.toInt() else Color.WHITE
        val mutedColor = if (isLightTheme(theme)) 0xFF475569.toInt() else Color.argb(195, 226, 232, 240)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)

        paint.color = if (theme == "gradient") Color.WHITE else primary
        paint.typeface = resolveTypeface(font, true)
        paint.textSize = 28f
        canvas.drawText("PIXEL & S24 SYSTEM HUB", 52f, 82f, paint)

        paint.color = textColor
        paint.textSize = 44f
        canvas.drawText(
            String.format(Locale.US, "RAM %.1f GB   •   Disk %.0f GB   •   ⚡ %d%%", ramFreeGb, storageFreeGb, batPct),
            52f, 168f, paint
        )

        paint.color = mutedColor
        paint.typeface = resolveTypeface(font, false)
        paint.textSize = 30f
        val shortQuote = if (quote.length > 42) "${quote.take(42)}…" else quote
        canvas.drawText("“$shortQuote”", 52f, 272f, paint)
        return bmp
    }
}
