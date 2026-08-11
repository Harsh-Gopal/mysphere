package com.example.mobile

import android.content.Context
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper
import android.support.v4.media.MediaMetadataCompat
import android.support.v4.media.session.MediaSessionCompat
import android.support.v4.media.session.PlaybackStateCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import java.io.IOException

class MediaControlPlugin : FlutterPlugin, MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context
    private var mediaPlayer: MediaPlayer? = null
    private var mediaSession: MediaSessionCompat? = null
    private var audioManager: AudioManager? = null
    
    // State tracking
    private var playbackState = "stopped"
    private var volume = 0.5
    private var position = 0L
    private var duration = 0L
    private var currentTrack: Map<String, Any>? = null
    
    // Position update handler
    private val handler = Handler(Looper.getMainLooper())
    private var positionUpdateRunnable: Runnable? = null

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "com.mysphere/media_control")
        channel.setMethodCallHandler(this)
        context = flutterPluginBinding.applicationContext
        
        setupAudioManager()
        setupMediaSession()
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        cleanup()
    }

    private fun setupAudioManager() {
        audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    }

    private fun setupMediaSession() {
        mediaSession = MediaSessionCompat(context, "MySphereMediaSession").apply {
            setCallback(object : MediaSessionCompat.Callback() {
                override fun onPlay() {
                    handlePlay()
                }

                override fun onPause() {
                    handlePause()
                }

                override fun onStop() {
                    handleStop()
                }

                override fun onSkipToNext() {
                    handleNext()
                }

                override fun onSkipToPrevious() {
                    handlePrevious()
                }

                override fun onSeekTo(pos: Long) {
                    handleSeek(pos)
                }
            })
            
            isActive = true
        }
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "initialize" -> {
                val arguments = call.arguments as? Map<String, Any>
                handleInitialize(arguments)
                
                // Return platform capabilities
                val capabilities = mapOf(
                    "supportsRemoteControl" to true,
                    "supportsSystemVolumeControl" to true,
                    "supportsMediaSession" to true,
                    "supportsNotificationControls" to true,
                    "framework" to "MediaSession",
                    "version" to "1.0.0"
                )
                result.success(capabilities)
            }
            "play" -> {
                handlePlay()
                result.success(null)
            }
            "pause" -> {
                handlePause()
                result.success(null)
            }
            "stop" -> {
                handleStop()
                result.success(null)
            }
            "next" -> {
                handleNext()
                result.success(null)
            }
            "previous" -> {
                handlePrevious()
                result.success(null)
            }
            "setVolume" -> {
                val volume = call.argument<Double>("volume") ?: 0.5
                handleSetVolume(volume)
                result.success(null)
            }
            "seek" -> {
                val position = call.argument<Int>("position") ?: 0
                handleSeek(position.toLong())
                result.success(null)
            }
            "loadTrack" -> {
                val trackData = call.arguments as? Map<String, Any>
                if (trackData != null) {
                    handleLoadTrack(trackData)
                    result.success(null)
                } else {
                    result.error("INVALID_ARGUMENTS", "Invalid track data", null)
                }
            }
            "getPlatformInfo" -> {
                val info = mapOf(
                    "platform" to "android",
                    "framework" to "MediaSession",
                    "version" to "1.0.0"
                )
                result.success(info)
            }
            "dispose" -> {
                handleDispose()
                result.success(null)
            }
            else -> {
                result.notImplemented()
            }
        }
    }

    private fun handleInitialize(arguments: Map<String, Any>?) {
        // Get system volume
        audioManager?.let { am ->
            val maxVolume = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            val currentVolume = am.getStreamVolume(AudioManager.STREAM_MUSIC)
            volume = if (maxVolume > 0) currentVolume.toDouble() / maxVolume else 0.5
        }
        
        // Log platform information
        arguments?.let { args ->
            val platform = args["platform"] as? String ?: "unknown"
            val capabilities = args["capabilities"] as? Map<String, Any> ?: emptyMap()
            android.util.Log.d("MediaControlPlugin", "Initializing Android media control for platform: $platform")
            android.util.Log.d("MediaControlPlugin", "Capabilities: $capabilities")
        }
        
        // Request audio focus
        requestAudioFocus()
        
        sendMediaStateUpdate()
    }
    
    private fun handleDispose() {
        stopPositionUpdates()
        mediaPlayer?.release()
        mediaPlayer = null
        mediaSession?.release()
        mediaSession = null
        
        // Abandon audio focus
        abandonAudioFocus()
        
        android.util.Log.d("MediaControlPlugin", "Android media control disposed")
    }
    
    private fun requestAudioFocus(): Boolean {
        return audioManager?.let { am ->
            val result = am.requestAudioFocus(
                audioFocusChangeListener,
                AudioManager.STREAM_MUSIC,
                AudioManager.AUDIOFOCUS_GAIN
            )
            result == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
        } ?: false
    }
    
    private fun abandonAudioFocus() {
        audioManager?.abandonAudioFocus(audioFocusChangeListener)
    }
    
    private val audioFocusChangeListener = AudioManager.OnAudioFocusChangeListener { focusChange ->
        when (focusChange) {
            AudioManager.AUDIOFOCUS_LOSS -> {
                // Lost focus for an unbounded amount of time: stop playback
                handleStop()
            }
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> {
                // Lost focus for a short time: pause playback
                if (playbackState == "playing") {
                    handlePause()
                }
            }
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK -> {
                // Lost focus but can duck (lower volume)
                mediaPlayer?.setVolume(volume.toFloat() * 0.3f, volume.toFloat() * 0.3f)
            }
            AudioManager.AUDIOFOCUS_GAIN -> {
                // Regained focus: restore volume and potentially resume
                mediaPlayer?.setVolume(volume.toFloat(), volume.toFloat())
            }
        }
    }
    
    private fun sendPlatformError(code: String, message: String) {
        val errorData = mapOf(
            "code" to code,
            "error" to message,
            "platform" to "android"
        )
        channel.invokeMethod("onPlatformError", errorData)
    }

    private fun handlePlay() {
        mediaPlayer?.let { player ->
            try {
                if (!player.isPlaying) {
                    player.start()
                    playbackState = "playing"
                    startPositionUpdates()
                    updateMediaSession()
                }
            } catch (e: IllegalStateException) {
                playbackState = "stopped"
            }
        } ?: run {
            playbackState = "stopped"
        }
        
        sendMediaStateUpdate()
    }

    private fun handlePause() {
        mediaPlayer?.let { player ->
            if (player.isPlaying) {
                player.pause()
                playbackState = "paused"
                stopPositionUpdates()
                updateMediaSession()
            }
        }
        
        sendMediaStateUpdate()
    }

    private fun handleStop() {
        mediaPlayer?.let { player ->
            if (player.isPlaying) {
                player.stop()
            }
            player.seekTo(0)
            position = 0
            playbackState = "stopped"
            stopPositionUpdates()
            updateMediaSession()
        }
        
        sendMediaStateUpdate()
    }

    private fun handleNext() {
        // For now, just stop current track
        handleStop()
    }

    private fun handlePrevious() {
        // For now, just restart current track
        mediaPlayer?.seekTo(0)
        position = 0
        updateMediaSession()
        sendMediaStateUpdate()
    }

    private fun handleSetVolume(newVolume: Double) {
        volume = newVolume.coerceIn(0.0, 1.0)
        
        mediaPlayer?.setVolume(volume.toFloat(), volume.toFloat())
        
        // Also update system volume
        audioManager?.let { am ->
            val maxVolume = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            val systemVolume = (volume * maxVolume).toInt()
            am.setStreamVolume(AudioManager.STREAM_MUSIC, systemVolume, 0)
        }
        
        updateMediaSession()
        sendMediaStateUpdate()
    }

    private fun handleSeek(positionMs: Long) {
        mediaPlayer?.let { player ->
            val seekPosition = positionMs.coerceIn(0, duration)
            player.seekTo(seekPosition.toInt())
            position = seekPosition
            updateMediaSession()
        }
        
        sendMediaStateUpdate()
    }

    private fun handleLoadTrack(trackData: Map<String, Any>) {
        val assetPath = trackData["assetPath"] as? String
        if (assetPath == null) {
            return
        }

        try {
            // Clean up existing player
            mediaPlayer?.release()
            
            // Create new MediaPlayer
            mediaPlayer = MediaPlayer().apply {
                // Load asset from Flutter assets
                val assetManager = context.assets
                val afd = assetManager.openFd(assetPath)
                setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
                
                prepare()
                
                this@MediaControlPlugin.duration = this.duration.toLong()
                position = 0
                playbackState = "stopped"
                
                setVolume(volume.toFloat(), volume.toFloat())
                
                setOnCompletionListener {
                    playbackState = "stopped"
                    position = 0
                    stopPositionUpdates()
                    updateMediaSession()
                    sendMediaStateUpdate()
                }
                
                setOnErrorListener { _, what, extra ->
                    playbackState = "stopped"
                    sendMediaStateUpdate()
                    true
                }
            }
            
            currentTrack = trackData
            updateMediaSession()
            
        } catch (e: IOException) {
            playbackState = "stopped"
            currentTrack = null
        }
        
        sendMediaStateUpdate()
    }

    private fun startPositionUpdates() {
        stopPositionUpdates()
        positionUpdateRunnable = object : Runnable {
            override fun run() {
                mediaPlayer?.let { player ->
                    if (player.isPlaying) {
                        position = player.currentPosition.toLong()
                        sendMediaStateUpdate()
                        handler.postDelayed(this, 100)
                    }
                }
            }
        }
        handler.post(positionUpdateRunnable!!)
    }

    private fun stopPositionUpdates() {
        positionUpdateRunnable?.let { runnable ->
            handler.removeCallbacks(runnable)
            positionUpdateRunnable = null
        }
    }

    private fun updateMediaSession() {
        mediaSession?.let { session ->
            // Update playback state
            val stateBuilder = PlaybackStateCompat.Builder()
                .setActions(
                    PlaybackStateCompat.ACTION_PLAY or
                    PlaybackStateCompat.ACTION_PAUSE or
                    PlaybackStateCompat.ACTION_STOP or
                    PlaybackStateCompat.ACTION_SKIP_TO_NEXT or
                    PlaybackStateCompat.ACTION_SKIP_TO_PREVIOUS or
                    PlaybackStateCompat.ACTION_SEEK_TO
                )
                .setState(
                    when (playbackState) {
                        "playing" -> PlaybackStateCompat.STATE_PLAYING
                        "paused" -> PlaybackStateCompat.STATE_PAUSED
                        else -> PlaybackStateCompat.STATE_STOPPED
                    },
                    position,
                    if (playbackState == "playing") 1.0f else 0.0f
                )
            
            session.setPlaybackState(stateBuilder.build())
            
            // Update metadata
            currentTrack?.let { track ->
                val metadataBuilder = MediaMetadataCompat.Builder()
                    .putString(MediaMetadataCompat.METADATA_KEY_TITLE, track["title"] as? String ?: "Unknown")
                    .putString(MediaMetadataCompat.METADATA_KEY_ARTIST, track["artist"] as? String ?: "Unknown Artist")
                    .putString(MediaMetadataCompat.METADATA_KEY_ALBUM, track["album"] as? String ?: "")
                    .putLong(MediaMetadataCompat.METADATA_KEY_DURATION, duration)
                
                session.setMetadata(metadataBuilder.build())
            }
        }
    }

    private fun sendMediaStateUpdate() {
        val state = mapOf(
            "playbackState" to playbackState,
            "volume" to volume,
            "position" to position,
            "duration" to duration,
            "isShuffleEnabled" to false,
            "isRepeatEnabled" to false,
            "currentTrack" to currentTrack
        )
        
        channel.invokeMethod("onMediaStateChanged", state)
    }

    private fun cleanup() {
        stopPositionUpdates()
        mediaPlayer?.release()
        mediaPlayer = null
        mediaSession?.release()
        mediaSession = null
    }
}