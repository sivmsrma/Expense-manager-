package com.shivam.finzy.finzy

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.*
import android.graphics.drawable.Drawable
import android.graphics.drawable.Icon
import android.os.Build

object IconPackHelper {

    fun getLaunchableApps(context: Context): List<Map<String, String>> {
        val pm = context.packageManager
        val intent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolved = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0L))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(intent, 0)
        }

        val seen = HashSet<String>()
        val result = mutableListOf<Map<String, String>>()
        for (info in resolved) {
            val pkg = info.activityInfo?.packageName ?: continue
            if (pkg == context.packageName || !seen.add(pkg)) continue
            val label = info.loadLabel(pm)?.toString()?.trim() ?: pkg
            result.add(mapOf("package" to pkg, "label" to label))
        }
        result.sortBy { it["label"]?.lowercase() }
        return result
    }

    fun pinThemedAppShortcut(
        context: Context,
        targetPackage: String,
        label: String,
        packKey: String
    ): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val sm = context.getSystemService(ShortcutManager::class.java) ?: return false
        if (!sm.isRequestPinShortcutSupported) return false

        val pm = context.packageManager
        val launchIntent = pm.getLaunchIntentForPackage(targetPackage) ?: return false
        val rawIcon = try {
            pm.getApplicationIcon(targetPackage)
        } catch (_: Exception) {
            return false
        }

        val styledBmp = renderStyledIcon(rawIcon, packKey)
        val shortcutId = "finzy_pack_${packKey}_${targetPackage}_${System.currentTimeMillis()}"
        val shortcut = ShortcutInfo.Builder(context, shortcutId)
            .setShortLabel(label)
            .setIcon(Icon.createWithBitmap(styledBmp))
            .setIntent(launchIntent)
            .build()

        return sm.requestPinShortcut(shortcut, null)
    }

    private fun renderStyledIcon(drawable: Drawable, packKey: String): Bitmap {
        val size = 192
        val out = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val rect = RectF(6f, 6f, size - 6f, size - 6f)

        // Draw pack background surface
        when (packKey) {
            "nothing" -> {
                paint.color = 0xFF0D0D0D.toInt()
                canvas.drawRoundRect(rect, 54f, 54f, paint)
                paint.color = Color.argb(60, 255, 255, 255)
                paint.style = Paint.Style.STROKE
                paint.strokeWidth = 3f
                paint.pathEffect = DashPathEffect(floatArrayOf(6f, 8f), 0f)
                canvas.drawRoundRect(RectF(14f, 14f, size - 14f, size - 14f), 46f, 46f, paint)
                paint.pathEffect = null
                paint.style = Paint.Style.FILL
            }
            "pixel" -> {
                paint.color = 0xFFD3E3FD.toInt()
                canvas.drawCircle(size / 2f, size / 2f, (size - 12f) / 2f, paint)
            }
            "monochrome" -> {
                paint.color = 0xFF18181B.toInt()
                canvas.drawRoundRect(rect, 54f, 54f, paint)
            }
            "neon" -> {
                paint.shader = LinearGradient(0f, 0f, size.toFloat(), size.toFloat(), 0xFF090D16.toInt(), 0xFF1E1B4B.toInt(), Shader.TileMode.CLAMP)
                canvas.drawRoundRect(rect, 54f, 54f, paint)
                paint.shader = null
                paint.style = Paint.Style.STROKE
                paint.strokeWidth = 6f
                paint.shader = LinearGradient(0f, 0f, size.toFloat(), size.toFloat(), 0xFF00F5D4.toInt(), 0xFFF72585.toInt(), Shader.TileMode.CLAMP)
                canvas.drawRoundRect(RectF(9f, 9f, size - 9f, size - 9f), 50f, 50f, paint)
                paint.shader = null
                paint.style = Paint.Style.FILL
            }
            "glass" -> {
                paint.shader = LinearGradient(0f, 0f, size.toFloat(), size.toFloat(), 0xCC60A5FA.toInt(), 0xCCA78BFA.toInt(), Shader.TileMode.CLAMP)
                canvas.drawRoundRect(rect, 54f, 54f, paint)
                paint.shader = null
                paint.style = Paint.Style.STROKE
                paint.strokeWidth = 4f
                paint.color = Color.argb(140, 255, 255, 255)
                canvas.drawRoundRect(RectF(8f, 8f, size - 8f, size - 8f), 52f, 52f, paint)
                paint.style = Paint.Style.FILL
            }
            "dark" -> {
                paint.color = 0xFF0F172A.toInt()
                canvas.drawRoundRect(rect, 54f, 54f, paint)
            }
            "emerald" -> {
                paint.shader = LinearGradient(0f, 0f, size.toFloat(), size.toFloat(), 0xFF10B981.toInt(), 0xFF0D9488.toInt(), Shader.TileMode.CLAMP)
                canvas.drawRoundRect(rect, 54f, 54f, paint)
                paint.shader = null
            }
            "gold" -> {
                paint.shader = LinearGradient(0f, 0f, size.toFloat(), size.toFloat(), 0xFFF59E0B.toInt(), 0xFFB45309.toInt(), Shader.TileMode.CLAMP)
                canvas.drawRoundRect(rect, 54f, 54f, paint)
                paint.shader = null
            }
            "minimal" -> {
                paint.color = 0xFFF8F9FE.toInt()
                canvas.drawRoundRect(rect, 54f, 54f, paint)
            }
            else -> {
                paint.shader = LinearGradient(0f, 0f, size.toFloat(), size.toFloat(), 0xFFFF6B6B.toInt(), 0xFF9B51E0.toInt(), Shader.TileMode.CLAMP)
                canvas.drawRoundRect(rect, 54f, 54f, paint)
                paint.shader = null
            }
        }

        // Render source app icon into centered bitmap with pack tinting
        val fgSize = (size * 0.56f).toInt()
        val fgBmp = Bitmap.createBitmap(fgSize, fgSize, Bitmap.Config.ARGB_8888)
        val fgCanvas = Canvas(fgBmp)
        drawable.setBounds(0, 0, fgSize, fgSize)
        drawable.draw(fgCanvas)

        val fgPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        when (packKey) {
            "nothing", "monochrome" -> {
                val cm = ColorMatrix().apply { setSaturation(0f) }
                fgPaint.colorFilter = ColorMatrixColorFilter(cm)
            }
            "pixel" -> {
                fgPaint.colorFilter = PorterDuffColorFilter(0xFF0B57D0.toInt(), PorterDuff.Mode.SRC_ATOP)
            }
        }

        val left = (size - fgSize) / 2f
        canvas.drawBitmap(fgBmp, left, left, fgPaint)
        fgBmp.recycle()

        // Signature Nothing OS red dot accent
        if (packKey == "nothing") {
            paint.color = 0xFFFF2E2E.toInt()
            canvas.drawCircle(size - 34f, 34f, 8f, paint)
        }
        return out
    }
}
