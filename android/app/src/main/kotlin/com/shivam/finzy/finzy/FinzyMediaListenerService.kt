package com.shivam.finzy.finzy

import android.content.ComponentName
import android.content.Context
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.view.KeyEvent

class FinzyMediaListenerService : NotificationListenerService() {
    private var sessionManager: MediaSessionManager? = null
    private var activeController: MediaController? = null

    private val controllerCallback = object : MediaController.Callback() {
        override fun onMetadataChanged(metadata: MediaMetadata?) {
            syncController(activeController)
        }

        override fun onPlaybackStateChanged(state: PlaybackState?) {
            syncController(activeController)
        }
    }

    private val sessionsListener = MediaSessionManager.OnActiveSessionsChangedListener { controllers ->
        attachTopController(controllers)
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        try {
            val mgr = getSystemService(Context.MEDIA_SESSION_SERVICE) as? MediaSessionManager
            sessionManager = mgr
            val cn = ComponentName(this, FinzyMediaListenerService::class.java)
            mgr?.addOnActiveSessionsChangedListener(sessionsListener, cn)
            attachTopController(mgr?.getActiveSessions(cn))
        } catch (_: Exception) {}
    }

    override fun onListenerDisconnected() {
        try {
            activeController?.unregisterCallback(controllerCallback)
            sessionManager?.removeOnActiveSessionsChangedListener(sessionsListener)
        } catch (_: Exception) {}
        super.onListenerDisconnected()
    }

    private fun attachTopController(controllers: List<MediaController>?) {
        activeController?.unregisterCallback(controllerCallback)
        activeController = controllers?.firstOrNull()
        activeController?.registerCallback(controllerCallback)
        syncController(activeController)
    }

    private fun syncController(controller: MediaController?) {
        val meta = controller?.metadata
        val state = controller?.playbackState
        val title = meta?.getString(MediaMetadata.METADATA_KEY_TITLE)
            ?: meta?.getString(MediaMetadata.METADATA_KEY_DISPLAY_TITLE)
            ?: "Nothing Playing"
        val artist = meta?.getString(MediaMetadata.METADATA_KEY_ARTIST)
            ?: meta?.getString(MediaMetadata.METADATA_KEY_ALBUM_ARTIST)
            ?: "Tap Play or open Music app"
        val playing = state?.state == PlaybackState.STATE_PLAYING
        NativePrefs.saveMediaState(this, title, artist, playing)
        FinzyMusicWidgetProvider.refresh(this)
    }

    companion object {
        fun isNotificationAccessEnabled(context: Context): Boolean {
            val enabled = Settings.Secure.getString(
                context.contentResolver,
                "enabled_notification_listeners"
            ) ?: return false
            return enabled.contains(context.packageName)
        }

        fun dispatchMediaAction(context: Context, action: String) {
            try {
                val mgr = context.getSystemService(Context.MEDIA_SESSION_SERVICE) as? MediaSessionManager
                val cn = ComponentName(context, FinzyMediaListenerService::class.java)
                val controller = if (isNotificationAccessEnabled(context)) {
                    mgr?.getActiveSessions(cn)?.firstOrNull()
                } else null

                if (controller != null) {
                    val controls = controller.transportControls
                    when (action) {
                        "next" -> controls.skipToNext()
                        "prev" -> controls.skipToPrevious()
                        "play_pause" -> {
                            val isPlaying = controller.playbackState?.state == PlaybackState.STATE_PLAYING
                            if (isPlaying) controls.pause() else controls.play()
                        }
                    }
                    return
                }
            } catch (_: Exception) {}

            // Fallback via standard AudioManager media key events
            val audio = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
            val keyCode = when (action) {
                "next" -> KeyEvent.KEYCODE_MEDIA_NEXT
                "prev" -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
                else -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
            }
            audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
            audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_UP, keyCode))
        }
    }
}
