package com.shivam.finzy.finzy

import android.Manifest
import android.app.WallpaperManager
import android.app.admin.DevicePolicyManager
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "com.shivam.finzy.finzy/device_customizer"
    private var pendingCameraResult: MethodChannel.Result? = null
    private val cameraReqCode = 4102

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialRoute" -> {
                        val route = intent?.getStringExtra("finzy_route")
                        intent?.removeExtra("finzy_route")
                        result.success(route)
                    }
                    "syncConfig" -> {
                        val args = call.arguments as? Map<*, *>
                        if (args != null) {
                            NativePrefs.saveConfigMap(this, args)
                            refreshWidgets()
                        }
                        result.success(true)
                    }
                    "openLiveWallpaperPicker" -> {
                        try {
                            val intent = Intent(WallpaperManager.ACTION_CHANGE_LIVE_WALLPAPER).apply {
                                putExtra(
                                    WallpaperManager.EXTRA_LIVE_WALLPAPER_COMPONENT,
                                    ComponentName(this@MainActivity, FinzyLiveWallpaperService::class.java)
                                )
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            try {
                                startActivity(Intent(WallpaperManager.ACTION_LIVE_WALLPAPER_CHOOSER))
                                result.success(true)
                            } catch (_: Exception) {
                                result.success(false)
                            }
                        }
                    }
                    "setStaticWallpaper" -> {
                        val path = call.argument<String>("path")
                        val target = call.argument<Int>("target") ?: 3
                        if (path == null) {
                            result.success(false)
                        } else {
                            Thread {
                                val ok = try {
                                    val bmp = BitmapFactory.decodeFile(path)
                                    val wm = WallpaperManager.getInstance(applicationContext)
                                    if (bmp != null) {
                                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                                            val flags = when (target) {
                                                1 -> WallpaperManager.FLAG_SYSTEM
                                                2 -> WallpaperManager.FLAG_LOCK
                                                else -> WallpaperManager.FLAG_SYSTEM or WallpaperManager.FLAG_LOCK
                                            }
                                            wm.setBitmap(bmp, null, true, flags)
                                        } else {
                                            wm.setBitmap(bmp)
                                        }
                                        bmp.recycle()
                                        true
                                    } else false
                                } catch (_: Exception) {
                                    false
                                }
                                runOnUiThread { result.success(ok) }
                            }.start()
                        }
                    }
                    "canDrawOverlays" -> result.success(Settings.canDrawOverlays(this))
                    "requestOverlayPermission" -> {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName")
                        )
                        startActivity(intent)
                        result.success(true)
                    }
                    "previewChargingAnimation" -> {
                        startActivity(
                            Intent(this, ChargingOverlayActivity::class.java).apply {
                                putExtra("preview", true)
                            }
                        )
                        result.success(true)
                    }
                    "pinHomeWidget" -> {
                        val kind = call.argument<String>("kind") ?: "clock"
                        val cls = when (kind) {
                            "finance" -> FinzyFinanceWidgetProvider::class.java
                            "countdown" -> FinzyCountdownWidgetProvider::class.java
                            "music" -> FinzyMusicWidgetProvider::class.java
                            "utility" -> FinzyUtilityWidgetProvider::class.java
                            else -> FinzyClockWidgetProvider::class.java
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val awm = AppWidgetManager.getInstance(this)
                            val cn = ComponentName(this, cls)
                            if (awm.isRequestPinAppWidgetSupported) {
                                awm.requestPinAppWidget(cn, null, null)
                                result.success(true)
                            } else {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                    }
                    "hasNotificationListenerPermission" -> {
                        result.success(FinzyMediaListenerService.isNotificationAccessEnabled(this))
                    }
                    "openNotificationListenerSettings" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    "refreshAllWidgets" -> {
                        refreshWidgets()
                        result.success(true)
                    }
                    "switchAppIcon" -> {
                        val key = call.argument<String>("icon_key") ?: "default"
                        result.success(applyAppIconAlias(key))
                    }
                    "hasCameraPermission" -> {
                        val granted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.CAMERA
                        ) == PackageManager.PERMISSION_GRANTED
                        result.success(granted)
                    }
                    "requestCameraPermission" -> {
                        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA)
                            == PackageManager.PERMISSION_GRANTED
                        ) {
                            result.success(true)
                        } else {
                            pendingCameraResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.CAMERA),
                                cameraReqCode
                            )
                        }
                    }
                    "captureIntruderSnapshot" -> {
                        IntruderCameraHelper.captureFrontSnapshot(applicationContext) { path ->
                            result.success(path)
                        }
                    }
                    "isDeviceAdminActive" -> {
                        val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as? DevicePolicyManager
                        val admin = ComponentName(this, FinzyDeviceAdminReceiver::class.java)
                        result.success(dpm?.isAdminActive(admin) == true)
                    }
                    "requestDeviceAdmin" -> {
                        val admin = ComponentName(this, FinzyDeviceAdminReceiver::class.java)
                        val intent = Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN).apply {
                            putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN, admin)
                            putExtra(
                                DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                                getString(R.string.device_admin_desc)
                            )
                        }
                        startActivity(intent)
                        result.success(true)
                    }
                    "removeDeviceAdmin" -> {
                        val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as? DevicePolicyManager
                        val admin = ComponentName(this, FinzyDeviceAdminReceiver::class.java)
                        if (dpm?.isAdminActive(admin) == true) {
                            dpm.removeActiveAdmin(admin)
                        }
                        result.success(true)
                    }
                    "consumePendingDeviceLockAlerts" -> {
                        result.success(NativePrefs.consumeDeviceLockAlerts(this))
                    }
                    "getInstalledApps" -> {
                        Thread {
                            val apps = IconPackHelper.getLaunchableApps(applicationContext)
                            runOnUiThread { result.success(apps) }
                        }.start()
                    }
                    "pinThemedAppShortcut" -> {
                        val pkg = call.argument<String>("package")
                        val label = call.argument<String>("label") ?: "App"
                        val packKey = call.argument<String>("pack_key") ?: "nothing"
                        if (pkg == null) {
                            result.success(false)
                        } else {
                            result.success(
                                IconPackHelper.pinThemedAppShortcut(
                                    applicationContext,
                                    pkg,
                                    label,
                                    packKey
                                )
                            )
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == cameraReqCode) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingCameraResult?.success(granted)
            pendingCameraResult = null
        }
    }

    private fun refreshWidgets() {
        FinzyClockWidgetProvider.refresh(this)
        FinzyFinanceWidgetProvider.refresh(this)
        FinzyCountdownWidgetProvider.refresh(this)
        FinzyMusicWidgetProvider.refresh(this)
        FinzyUtilityWidgetProvider.refresh(this)
    }

    private fun applyAppIconAlias(key: String): Boolean {
        val aliases = mapOf(
            "default" to "com.shivam.finzy.finzy.MainActivityDefault",
            "nothing" to "com.shivam.finzy.finzy.MainActivityNothing",
            "pixel" to "com.shivam.finzy.finzy.MainActivityPixel",
            "monochrome" to "com.shivam.finzy.finzy.MainActivityMonochrome",
            "neon" to "com.shivam.finzy.finzy.MainActivityNeon",
            "glass" to "com.shivam.finzy.finzy.MainActivityGlass",
            "dark" to "com.shivam.finzy.finzy.MainActivityDark",
            "emerald" to "com.shivam.finzy.finzy.MainActivityEmerald",
            "gold" to "com.shivam.finzy.finzy.MainActivityGold",
            "minimal" to "com.shivam.finzy.finzy.MainActivityMinimal"
        )
        val target = aliases[key] ?: aliases["default"]!!
        return try {
            val pm = packageManager
            for ((_, clsName) in aliases) {
                val state = if (clsName == target) {
                    PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                } else {
                    PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                }
                pm.setComponentEnabledSetting(
                    ComponentName(this, clsName),
                    state,
                    PackageManager.DONT_KILL_APP
                )
            }
            true
        } catch (_: Exception) {
            false
        }
    }
}
