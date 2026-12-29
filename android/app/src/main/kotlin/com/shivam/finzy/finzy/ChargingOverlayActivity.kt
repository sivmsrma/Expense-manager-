package com.shivam.finzy.finzy

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.*
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.View
import android.view.WindowManager
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

class ChargingOverlayActivity : Activity() {
    private lateinit var canvasView: ChargingCanvasView
    private var batteryPct = 80
    private var speedLabel = "Fast Charging"
    private var isPreview = false
    private val autoCloseHandler = Handler(Looper.getMainLooper())

    private val batteryReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == Intent.ACTION_POWER_DISCONNECTED && !isPreview) {
                finish()
                return
            }
            val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, 80)
            val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, 100)
            batteryPct = if (scale > 0) (level * 100) / scale else 80
            val plugged = intent.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0)
            speedLabel = when (plugged) {
                BatteryManager.BATTERY_PLUGGED_WIRELESS -> "Wireless Charging"
                BatteryManager.BATTERY_PLUGGED_AC -> "Fast AC Charging"
                BatteryManager.BATTERY_PLUGGED_USB -> "USB Charging"
                else -> "Preview Mode"
            }
            canvasView.invalidate()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        isPreview = intent.getBooleanExtra("preview", false)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        }

        canvasView = ChargingCanvasView(this)
        canvasView.setOnClickListener { finish() }
        setContentView(canvasView)

        registerReceiver(
            batteryReceiver,
            IntentFilter().apply {
                addAction(Intent.ACTION_BATTERY_CHANGED)
                addAction(Intent.ACTION_POWER_DISCONNECTED)
            }
        )

        val displaySec = NativePrefs.prefs(this).getInt("charging_display_seconds", 15)
        if (displaySec > 0 && !isPreview) {
            autoCloseHandler.postDelayed({ finish() }, displaySec * 1000L)
        }
    }

    override fun onDestroy() {
        autoCloseHandler.removeCallbacksAndMessages(null)
        try {
            unregisterReceiver(batteryReceiver)
        } catch (_: Exception) {}
        super.onDestroy()
    }

    inner class ChargingCanvasView(context: Context) : View(context) {
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        private var phase = 0f
        private val ticker = object : Runnable {
            override fun run() {
                phase += 0.045f
                invalidate()
                postDelayed(this, 24L)
            }
        }

        override fun onAttachedToWindow() {
            super.onAttachedToWindow()
            post(ticker)
        }

        override fun onDetachedFromWindow() {
            removeCallbacks(ticker)
            super.onDetachedFromWindow()
        }

        override fun onDraw(canvas: Canvas) {
            val w = width.toFloat()
            val h = height.toFloat()
            canvas.drawColor(Color.BLACK)

            val sp = NativePrefs.prefs(context)
            val style = sp.getString("charging_style", "plasma") ?: "plasma"
            val primary = sp.getInt("primary_color_hex", 0xFFFF6B6B.toInt())
            val secondary = sp.getInt("secondary_color_hex", 0xFF9B51E0.toInt())

            // Subtle OLED burn-in shift
            val cx = w / 2f + sin(phase * 0.25f) * 8f
            val cy = h / 2f + cos(phase * 0.2f) * 8f
            val radius = min(w, h) * 0.28f

            when (style) {
                "liquid" -> drawLiquidStyle(canvas, cx, cy, radius, primary, secondary)
                "cyber" -> drawCyberStyle(canvas, cx, cy, radius, primary, secondary)
                "aurora_edge" -> drawAuroraEdgeStyle(canvas, w, h, cx, cy, radius, primary, secondary)
                else -> drawPlasmaStyle(canvas, cx, cy, radius, primary, secondary)
            }

            paint.style = Paint.Style.FILL
            paint.textAlign = Paint.Align.CENTER
            paint.color = Color.WHITE
            paint.textSize = radius * 0.48f
            paint.typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            canvas.drawText("$batteryPct%", cx, cy + radius * 0.14f, paint)

            paint.color = Color.argb(190, 226, 232, 240)
            paint.textSize = radius * 0.16f
            paint.typeface = Typeface.DEFAULT
            canvas.drawText("⚡ $speedLabel", cx, cy + radius * 1.48f, paint)

            paint.color = Color.argb(130, 148, 163, 184)
            paint.textSize = radius * 0.12f
            canvas.drawText("Tap anywhere to dismiss", cx, h * 0.9f, paint)
        }

        private fun drawPlasmaStyle(canvas: Canvas, cx: Float, cy: Float, r: Float, primary: Int, secondary: Int) {
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 16f
            paint.shader = SweepGradient(cx, cy, intArrayOf(primary, secondary, primary), null)
            canvas.save()
            canvas.rotate(phase * 45f, cx, cy)
            canvas.drawCircle(cx, cy, r, paint)
            canvas.restore()

            paint.shader = null
            paint.strokeWidth = 6f
            val pulse = r * (1.12f + 0.08f * sin(phase * 2f))
            paint.color = Color.argb(110, Color.red(secondary), Color.green(secondary), Color.blue(secondary))
            canvas.drawCircle(cx, cy, pulse, paint)
        }

        private fun drawLiquidStyle(canvas: Canvas, cx: Float, cy: Float, r: Float, primary: Int, secondary: Int) {
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 8f
            paint.color = Color.argb(90, 255, 255, 255)
            canvas.drawCircle(cx, cy, r, paint)

            val clip = Path().apply { addCircle(cx, cy, r - 6f, Path.Direction.CW) }
            canvas.save()
            canvas.clipPath(clip)
            val fillTop = (cy + r) - (2f * r * (batteryPct / 100f))
            val wavePath = Path().apply {
                moveTo(cx - r, cy + r)
                var x = cx - r
                while (x <= cx + r) {
                    val y = fillTop + sin(phase * 2.4f + x * 0.03f) * 14f
                    lineTo(x, y)
                    x += 8f
                }
                lineTo(cx + r, cy + r)
                close()
            }
            paint.style = Paint.Style.FILL
            paint.shader = LinearGradient(cx, cy - r, cx, cy + r, primary, secondary, Shader.TileMode.CLAMP)
            canvas.drawPath(wavePath, paint)
            paint.shader = null
            canvas.restore()
        }

        private fun drawCyberStyle(canvas: Canvas, cx: Float, cy: Float, r: Float, primary: Int, secondary: Int) {
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 18f
            paint.strokeCap = Paint.Cap.ROUND
            paint.color = Color.argb(60, 255, 255, 255)
            val arcRect = RectF(cx - r, cy - r, cx + r, cy + r)
            canvas.drawArc(arcRect, 135f, 270f, false, paint)

            paint.shader = SweepGradient(cx, cy, primary, secondary)
            canvas.drawArc(arcRect, 135f, 270f * (batteryPct / 100f), false, paint)
            paint.shader = null
            paint.strokeCap = Paint.Cap.BUTT
        }

        private fun drawAuroraEdgeStyle(
            canvas: Canvas,
            w: Float,
            h: Float,
            cx: Float,
            cy: Float,
            r: Float,
            primary: Int,
            secondary: Int
        ) {
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 22f
            val alpha = (140 + 100 * sin(phase * 2.5f)).toInt().coerceIn(50, 240)
            paint.shader = LinearGradient(0f, 0f, w, h, primary, secondary, Shader.TileMode.CLAMP)
            paint.alpha = alpha
            canvas.drawRoundRect(RectF(16f, 16f, w - 16f, h - 16f), 64f, 64f, paint)
            paint.alpha = 255
            paint.shader = null
            paint.strokeWidth = 10f
            paint.color = primary
            canvas.drawCircle(cx, cy, r * 0.9f, paint)
        }
    }
}
