package com.shivam.finzy.finzy

import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.*
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.MediaPlayer
import android.os.BatteryManager
import android.os.Handler
import android.os.Looper
import android.service.wallpaper.WallpaperService
import android.view.GestureDetector
import android.view.MotionEvent
import android.view.SurfaceHolder
import java.io.File
import java.text.SimpleDateFormat
import java.util.*
import kotlin.math.cos
import kotlin.math.sin

class FinzyLiveWallpaperService : WallpaperService() {

    override fun onCreateEngine(): Engine = FinzyWallpaperEngine()

    inner class FinzyWallpaperEngine : Engine(), SensorEventListener {
        private val handler = Handler(Looper.getMainLooper())
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        private var visible = false
        private var width = 0
        private var height = 0
        private var phase = 0f

        private var bitmap: Bitmap? = null
        private var loadedPhotoPath: String? = null
        private var mediaPlayer: MediaPlayer? = null
        private var loadedVideoPath: String? = null

        private var sensorManager: SensorManager? = null
        private var tiltX = 0f
        private var tiltY = 0f

        private var isCharging = false
        private var batteryPct = 100

        private val gestureDetector = GestureDetector(
            this@FinzyLiveWallpaperService,
            object : GestureDetector.SimpleOnGestureListener() {
                override fun onDoubleTap(e: MotionEvent): Boolean {
                    val sp = NativePrefs.prefs(this@FinzyLiveWallpaperService)
                    if (sp.getBoolean("double_tap_cycle_enabled", false)) {
                        cycleLocalWallpaper()
                    }
                    return true
                }
            }
        )

        private val batteryReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                val status = intent.getIntExtra(BatteryManager.EXTRA_STATUS, -1)
                isCharging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
                    status == BatteryManager.BATTERY_STATUS_FULL
                val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, 100)
                val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, 100)
                batteryPct = if (scale > 0) (level * 100) / scale else 100
            }
        }

        private val drawRunnable = object : Runnable {
            override fun run() {
                if (!visible) return
                drawFrame()
                phase += 0.025f
                if (phase > 628f) phase = 0f
                handler.postDelayed(this, 33L) // ~30 fps battery-safe loop
            }
        }

        override fun onCreate(surfaceHolder: SurfaceHolder) {
            super.onCreate(surfaceHolder)
            sensorManager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
            registerReceiver(batteryReceiver, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
            setTouchEventsEnabled(true)
        }

        override fun onSurfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) {
            super.onSurfaceChanged(holder, format, width, height)
            this.width = width
            this.height = height
            syncMediaMode()
        }

        override fun onVisibilityChanged(visible: Boolean) {
            this.visible = visible
            if (visible) {
                registerSensorIfNeeded()
                syncMediaMode()
                if (NativePrefs.prefs(this@FinzyLiveWallpaperService).getString("wallpaper_mode", "aurora") == "video") {
                    mediaPlayer?.start()
                } else {
                    handler.removeCallbacks(drawRunnable)
                    handler.post(drawRunnable)
                }
            } else {
                handler.removeCallbacks(drawRunnable)
                sensorManager?.unregisterListener(this)
                mediaPlayer?.let {
                    if (it.isPlaying) it.pause()
                }
            }
        }

        override fun onTouchEvent(event: MotionEvent) {
            gestureDetector.onTouchEvent(event)
            super.onTouchEvent(event)
        }

        override fun onSurfaceDestroyed(holder: SurfaceHolder) {
            visible = false
            handler.removeCallbacks(drawRunnable)
            sensorManager?.unregisterListener(this)
            releaseVideo()
            super.onSurfaceDestroyed(holder)
        }

        override fun onDestroy() {
            try {
                unregisterReceiver(batteryReceiver)
            } catch (_: Exception) {}
            handler.removeCallbacks(drawRunnable)
            sensorManager?.unregisterListener(this)
            releaseVideo()
            bitmap?.recycle()
            bitmap = null
            super.onDestroy()
        }

        private fun registerSensorIfNeeded() {
            val parallax = NativePrefs.prefs(this@FinzyLiveWallpaperService)
                .getBoolean("parallax_enabled", true)
            if (!parallax) return
            val gyro = sensorManager?.getDefaultSensor(Sensor.TYPE_GAME_ROTATION_VECTOR)
                ?: sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
            if (gyro != null) {
                sensorManager?.registerListener(this, gyro, SensorManager.SENSOR_DELAY_UI)
            }
        }

        override fun onSensorChanged(event: SensorEvent) {
            if (event.values.size >= 2) {
                tiltX = (tiltX * 0.85f) + (event.values[0].coerceIn(-1f, 1f) * 0.15f)
                tiltY = (tiltY * 0.85f) + (event.values[1].coerceIn(-1f, 1f) * 0.15f)
            }
        }

        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

        private fun cycleLocalWallpaper() {
            val sp = NativePrefs.prefs(this@FinzyLiveWallpaperService)
            val cacheDir = File(filesDir.parentFile, "app_flutter/wallpaper_cache")
            val customDir = File(filesDir.parentFile, "app_flutter/wallpapers_custom")
            val candidates = mutableListOf<File>()
            listOf(cacheDir, customDir).forEach { dir ->
                dir.listFiles()?.filter { f ->
                    val n = f.name.lowercase()
                    n.endsWith(".jpg") || n.endsWith(".png") || n.endsWith(".webp")
                }?.let { candidates.addAll(it) }
            }
            if (candidates.isEmpty()) return
            val current = sp.getString("wallpaper_source_path", null)
            val idx = candidates.indexOfFirst { it.absolutePath == current }
            val next = candidates[(idx + 1) % candidates.size]
            sp.edit()
                .putString("wallpaper_mode", "photo")
                .putString("wallpaper_source_path", next.absolutePath)
                .apply()
            syncMediaMode()
        }

        private fun syncMediaMode() {
            val sp = NativePrefs.prefs(this@FinzyLiveWallpaperService)
            val mode = sp.getString("wallpaper_mode", "aurora") ?: "aurora"
            val path = sp.getString("wallpaper_source_path", null)

            if (mode == "video" && path != null && File(path).exists()) {
                handler.removeCallbacks(drawRunnable)
                if (loadedVideoPath != path || mediaPlayer == null) {
                    releaseVideo()
                    try {
                        val mp = MediaPlayer().apply {
                            setDataSource(path)
                            setSurface(surfaceHolder.surface)
                            isLooping = true
                            setVolume(0f, 0f)
                            setVideoScalingMode(MediaPlayer.VIDEO_SCALING_MODE_SCALE_TO_FIT_WITH_CROPPING)
                            prepare()
                            if (visible) start()
                        }
                        mediaPlayer = mp
                        loadedVideoPath = path
                    } catch (_: Exception) {
                        releaseVideo()
                    }
                }
            } else {
                releaseVideo()
                if (mode == "photo" && path != null && path != loadedPhotoPath) {
                    bitmap?.recycle()
                    bitmap = try {
                        BitmapFactory.decodeFile(path)
                    } catch (_: Exception) {
                        null
                    }
                    loadedPhotoPath = path
                }
            }
        }

        private fun releaseVideo() {
            loadedVideoPath = null
            mediaPlayer?.let {
                try {
                    if (it.isPlaying) it.stop()
                    it.release()
                } catch (_: Exception) {}
            }
            mediaPlayer = null
        }

        private fun drawFrame() {
            if (width <= 0 || height <= 0) return
            val canvas = try {
                surfaceHolder.lockCanvas()
            } catch (_: Exception) {
                null
            } ?: return

            try {
                val sp = NativePrefs.prefs(this@FinzyLiveWallpaperService)
                val mode = sp.getString("wallpaper_mode", "aurora") ?: "aurora"
                val primary = sp.getInt("primary_color_hex", 0xFFFF6B6B.toInt())
                val secondary = sp.getInt("secondary_color_hex", 0xFF9B51E0.toInt())
                val parallax = sp.getBoolean("parallax_enabled", true)

                if (mode == "photo" && bitmap != null) {
                    drawPhotoWithParallax(canvas, bitmap!!, parallax)
                } else {
                    drawAuroraGradient(canvas, primary, secondary, parallax)
                }

                if (sp.getBoolean("show_finance_overlay", true)) {
                    drawFinancePill(canvas, sp, primary, secondary)
                }

                if (isCharging && sp.getBoolean("charging_animation_enabled", true)) {
                    drawChargingEdgePulse(canvas, primary, secondary)
                }
            } finally {
                try {
                    surfaceHolder.unlockCanvasAndPost(canvas)
                } catch (_: Exception) {}
            }
        }

        private fun drawAuroraGradient(canvas: Canvas, primary: Int, secondary: Int, parallax: Boolean) {
            val shiftX = if (parallax) tiltX * width * 0.08f else 0f
            val shiftY = if (parallax) tiltY * height * 0.08f else 0f

            paint.shader = LinearGradient(
                0f,
                0f,
                width.toFloat(),
                height.toFloat(),
                intArrayOf(primary, secondary, 0xFF1E1B4B.toInt()),
                floatArrayOf(0f, 0.55f, 1f),
                Shader.TileMode.CLAMP
            )
            canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), paint)
            paint.shader = null

            // Animated soft aurora orbs
            val cx1 = width * 0.3f + sin(phase) * width * 0.14f + shiftX
            val cy1 = height * 0.28f + cos(phase * 0.7f) * height * 0.09f + shiftY
            paint.shader = RadialGradient(
                cx1, cy1, width * 0.55f,
                Color.argb(110, Color.red(primary), Color.green(primary), Color.blue(primary)),
                Color.TRANSPARENT,
                Shader.TileMode.CLAMP
            )
            canvas.drawCircle(cx1, cy1, width * 0.55f, paint)

            val cx2 = width * 0.72f + cos(phase * 0.8f) * width * 0.12f - shiftX
            val cy2 = height * 0.68f + sin(phase * 0.6f) * height * 0.1f - shiftY
            paint.shader = RadialGradient(
                cx2, cy2, width * 0.6f,
                Color.argb(115, Color.red(secondary), Color.green(secondary), Color.blue(secondary)),
                Color.TRANSPARENT,
                Shader.TileMode.CLAMP
            )
            canvas.drawCircle(cx2, cy2, width * 0.6f, paint)
            paint.shader = null
        }

        private fun drawPhotoWithParallax(canvas: Canvas, bmp: Bitmap, parallax: Boolean) {
            val scaleBase = maxOf(
                width.toFloat() / bmp.width.toFloat(),
                height.toFloat() / bmp.height.toFloat()
            ) * 1.08f
            val drawnW = bmp.width * scaleBase
            val drawnH = bmp.height * scaleBase
            val offsetX = (width - drawnW) / 2f + (if (parallax) tiltX * 26f else 0f)
            val offsetY = (height - drawnH) / 2f + (if (parallax) tiltY * 26f else 0f)
            val matrix = Matrix().apply {
                postScale(scaleBase, scaleBase)
                postTranslate(offsetX, offsetY)
            }
            canvas.drawColor(Color.BLACK)
            canvas.drawBitmap(bmp, matrix, paint)
        }

        private fun drawFinancePill(
            canvas: Canvas,
            sp: android.content.SharedPreferences,
            primary: Int,
            secondary: Int
        ) {
            val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
            val isLocked = km?.isKeyguardLocked == true
            val hideOnLock = sp.getBoolean("hide_balance_on_lock", true)
            val balance = if (isLocked && hideOnLock) "••••" else (sp.getString("balance_text", "₹0") ?: "₹0")
            val safeSpend = sp.getString("safe_spend_text", null)

            val pillW = width * 0.72f
            val pillH = height * 0.085f
            val left = (width - pillW) / 2f
            val top = height * 0.78f
            val rect = RectF(left, top, left + pillW, top + pillH)

            paint.style = Paint.Style.FILL
            paint.color = Color.argb(150, 15, 23, 42)
            canvas.drawRoundRect(rect, 44f, 44f, paint)

            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 2.5f
            paint.shader = LinearGradient(left, top, left + pillW, top + pillH, primary, secondary, Shader.TileMode.CLAMP)
            canvas.drawRoundRect(rect, 44f, 44f, paint)
            paint.shader = null
            paint.style = Paint.Style.FILL

            val timeText = SimpleDateFormat("hh:mm a", Locale.getDefault()).format(Date())
            paint.color = Color.WHITE
            paint.textSize = pillH * 0.34f
            paint.typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            canvas.drawText("Balance $balance", left + 36f, top + pillH * 0.45f, paint)

            paint.color = Color.argb(200, 226, 232, 240)
            paint.textSize = pillH * 0.24f
            paint.typeface = Typeface.DEFAULT
            val sub = if (safeSpend != null && !(isLocked && hideOnLock)) {
                "Safe today: $safeSpend • $timeText"
            } else {
                "Finzy Live • $timeText"
            }
            canvas.drawText(sub, left + 36f, top + pillH * 0.78f, paint)
        }

        private fun drawChargingEdgePulse(canvas: Canvas, primary: Int, secondary: Int) {
            val alpha = (110 + (sin(phase * 3f) * 85f)).toInt().coerceIn(40, 220)
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 14f
            paint.color = Color.argb(alpha, Color.red(primary), Color.green(primary), Color.blue(primary))
            val margin = 12f
            canvas.drawRoundRect(
                RectF(margin, margin, width - margin, height - margin),
                64f,
                64f,
                paint
            )

            paint.style = Paint.Style.FILL
            paint.color = Color.WHITE
            paint.textSize = width * 0.036f
            paint.textAlign = Paint.Align.CENTER
            canvas.drawText("⚡ Charging $batteryPct%", width / 2f, height * 0.91f, paint)
            paint.textAlign = Paint.Align.LEFT
        }
    }
}
