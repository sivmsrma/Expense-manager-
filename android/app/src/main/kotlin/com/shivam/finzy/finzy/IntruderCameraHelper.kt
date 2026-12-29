package com.shivam.finzy.finzy

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.ImageFormat
import android.hardware.camera2.*
import android.media.ImageReader
import android.os.Handler
import android.os.HandlerThread
import androidx.core.content.ContextCompat
import java.io.File
import java.io.FileOutputStream

object IntruderCameraHelper {

    fun captureFrontSnapshot(context: Context, onComplete: (String?) -> Unit) {
        if (ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA)
            != PackageManager.PERMISSION_GRANTED
        ) {
            onComplete(null)
            return
        }

        val manager = context.getSystemService(Context.CAMERA_SERVICE) as? CameraManager
        if (manager == null) {
            onComplete(null)
            return
        }

        val frontId = try {
            manager.cameraIdList.firstOrNull { id ->
                val chars = manager.getCameraCharacteristics(id)
                chars.get(CameraCharacteristics.LENS_FACING) == CameraCharacteristics.LENS_FACING_FRONT
            }
        } catch (_: Exception) {
            null
        }

        if (frontId == null) {
            onComplete(null)
            return
        }

        val thread = HandlerThread("FinzyIntruderCam").apply { start() }
        val handler = Handler(thread.looper)
        val mainHandler = Handler(context.mainLooper)
        var finished = false

        fun finishWith(path: String?, cam: CameraDevice?, reader: ImageReader?) {
            if (finished) return
            finished = true
            try { cam?.close() } catch (_: Exception) {}
            try { reader?.close() } catch (_: Exception) {}
            try { thread.quitSafely() } catch (_: Exception) {}
            mainHandler.post { onComplete(path) }
        }

        val reader = ImageReader.newInstance(640, 480, ImageFormat.JPEG, 2)
        var openedCamera: CameraDevice? = null

        // Safety timeout so camera never stays locked
        handler.postDelayed({ finishWith(null, openedCamera, reader) }, 5000L)

        try {
            manager.openCamera(frontId, object : CameraDevice.StateCallback() {
                override fun onOpened(camera: CameraDevice) {
                    openedCamera = camera
                    reader.setOnImageAvailableListener({ r ->
                        val image = try { r.acquireLatestImage() } catch (_: Exception) { null }
                        if (image == null) {
                            finishWith(null, camera, reader)
                            return@setOnImageAvailableListener
                        }
                        var savedPath: String? = null
                        try {
                            val buffer = image.planes[0].buffer
                            val bytes = ByteArray(buffer.remaining())
                            buffer.get(bytes)
                            val dir = File(context.filesDir, "intruder_logs").apply {
                                if (!exists()) mkdirs()
                            }
                            val file = File(dir, "intruder_${System.currentTimeMillis()}.jpg")
                            FileOutputStream(file).use { it.write(bytes) }
                            savedPath = file.absolutePath
                        } catch (_: Exception) {
                        } finally {
                            image.close()
                        }
                        finishWith(savedPath, camera, reader)
                    }, handler)

                    try {
                        @Suppress("DEPRECATION")
                        camera.createCaptureSession(
                            listOf(reader.surface),
                            object : CameraCaptureSession.StateCallback() {
                                override fun onConfigured(session: CameraCaptureSession) {
                                    try {
                                        val req = camera.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE).apply {
                                            addTarget(reader.surface)
                                            set(CaptureRequest.CONTROL_AF_MODE, CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_PICTURE)
                                            set(CaptureRequest.JPEG_QUALITY, 82.toByte())
                                        }.build()
                                        session.capture(req, null, handler)
                                    } catch (_: Exception) {
                                        finishWith(null, camera, reader)
                                    }
                                }

                                override fun onConfigureFailed(session: CameraCaptureSession) {
                                    finishWith(null, camera, reader)
                                }
                            },
                            handler
                        )
                    } catch (_: Exception) {
                        finishWith(null, camera, reader)
                    }
                }

                override fun onDisconnected(camera: CameraDevice) {
                    finishWith(null, camera, reader)
                }

                override fun onError(camera: CameraDevice, error: Int) {
                    finishWith(null, camera, reader)
                }
            }, handler)
        } catch (_: SecurityException) {
            finishWith(null, openedCamera, reader)
        } catch (_: Exception) {
            finishWith(null, openedCamera, reader)
        }
    }
}
