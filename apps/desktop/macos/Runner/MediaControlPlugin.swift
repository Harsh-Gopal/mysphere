import Cocoa
import FlutterMacOS
import AVFoundation
import MediaPlayer

public class MediaControlPlugin: NSObject, FlutterPlugin {
    private var channel: FlutterMethodChannel?
    private var audioPlayer: AVAudioPlayer?
    private var currentTrack: [String: Any]?
    private var playbackState: String = "stopped"
    private var volume: Double = 0.5
    private var position: TimeInterval = 0
    private var duration: TimeInterval = 0
    private var positionTimer: Timer?
    private var audioSession: AVAudioSession?
    private var isInitialized: Bool = false
    
    // Platform capabilities
    private let platformCapabilities: [String: Any] = [
        "supportsRemoteControl": true,
        "supportsSystemVolumeControl": true,
        "supportsMediaSession": true,
        "supportsNotificationControls": true,
        "framework": "AVFoundation",
        "version": "1.0.0"
    ]
    
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "com.mysphere/media_control", binaryMessenger: registrar.messenger)
        let instance = MediaControlPlugin()
        instance.channel = channel
        registrar.addMethodCallDelegate(instance, channel: channel)
    }
    
    private func setupAudioSession() {
        do {
            audioSession = AVAudioSession.sharedInstance()
            
            // Configure audio session for media playback
            try audioSession?.setCategory(.playback, mode: .default, options: [.allowAirPlay, .allowBluetooth])
            try audioSession?.setActive(true)
            
            // Set up remote control events
            setupRemoteCommandCenter()
            
            // Listen for audio session interruptions
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(handleAudioSessionInterruption),
                name: AVAudioSession.interruptionNotification,
                object: audioSession
            )
            
            // Listen for route changes (headphones, etc.)
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(handleAudioSessionRouteChange),
                name: AVAudioSession.routeChangeNotification,
                object: audioSession
            )
            
            isInitialized = true
            print("macOS Audio session initialized successfully")
            
        } catch {
            print("Failed to set up audio session: \(error)")
            sendPlatformError(code: "AUDIO_SESSION_FAILED", message: "Failed to initialize audio session: \(error.localizedDescription)")
        }
    }
    
    @objc private func handleAudioSessionInterruption(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else {
            return
        }
        
        switch type {
        case .began:
            // Interruption began - pause playback
            if playbackState == "playing" {
                handlePause()
            }
        case .ended:
            // Interruption ended - optionally resume playback
            if let optionsValue = userInfo[AVAudioSessionInterruptionOptionKey] as? UInt {
                let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
                if options.contains(.shouldResume) {
                    // Resume playback if appropriate
                    handlePlay()
                }
            }
        @unknown default:
            break
        }
    }
    
    @objc private func handleAudioSessionRouteChange(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let reasonValue = userInfo[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue: reasonValue) else {
            return
        }
        
        switch reason {
        case .oldDeviceUnavailable:
            // Headphones were unplugged - pause playback
            if playbackState == "playing" {
                handlePause()
            }
        default:
            break
        }
    }
    
    private func setupRemoteCommandCenter() {
        let commandCenter = MPRemoteCommandCenter.shared()
        
        commandCenter.playCommand.addTarget { [weak self] _ in
            self?.handlePlay()
            return .success
        }
        
        commandCenter.pauseCommand.addTarget { [weak self] _ in
            self?.handlePause()
            return .success
        }
        
        commandCenter.stopCommand.addTarget { [weak self] _ in
            self?.handleStop()
            return .success
        }
        
        commandCenter.nextTrackCommand.addTarget { [weak self] _ in
            self?.handleNext()
            return .success
        }
        
        commandCenter.previousTrackCommand.addTarget { [weak self] _ in
            self?.handlePrevious()
            return .success
        }
        
        commandCenter.changePlaybackPositionCommand.addTarget { [weak self] event in
            if let positionEvent = event as? MPChangePlaybackPositionCommandEvent {
                self?.handleSeek(to: positionEvent.positionTime)
                return .success
            }
            return .commandFailed
        }
    }
    
    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "initialize":
            handleInitialize(arguments: call.arguments, result: result)
        case "play":
            handlePlay()
            result(nil)
        case "pause":
            handlePause()
            result(nil)
        case "stop":
            handleStop()
            result(nil)
        case "next":
            handleNext()
            result(nil)
        case "previous":
            handlePrevious()
            result(nil)
        case "setVolume":
            if let args = call.arguments as? [String: Any],
               let volume = args["volume"] as? Double {
                handleSetVolume(volume: volume)
            }
            result(nil)
        case "seek":
            if let args = call.arguments as? [String: Any],
               let position = args["position"] as? Int {
                handleSeek(to: TimeInterval(position) / 1000.0)
            }
            result(nil)
        case "loadTrack":
            if let args = call.arguments as? [String: Any] {
                handleLoadTrack(trackData: args, result: result)
            } else {
                result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid track data", details: nil))
            }
        case "getPlatformInfo":
            result(platformCapabilities)
        case "dispose":
            handleDispose()
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    private func handleInitialize(arguments: Any?, result: @escaping FlutterResult) {
        // Set up audio session first
        setupAudioSession()
        
        // Initialize with system volume
        volume = Double(AVAudioSession.sharedInstance().outputVolume)
        
        // Log platform information
        if let args = arguments as? [String: Any] {
            let platform = args["platform"] as? String ?? "unknown"
            let capabilities = args["capabilities"] as? [String: Any] ?? [:]
            print("Initializing macOS media control for platform: \(platform)")
            print("Capabilities: \(capabilities)")
        }
        
        // Send initial state
        sendMediaStateUpdate()
        result(platformCapabilities)
    }
    
    private func handleDispose() {
        // Clean up resources
        stopPositionTimer()
        audioPlayer?.stop()
        audioPlayer = nil
        
        // Remove observers
        NotificationCenter.default.removeObserver(self)
        
        // Deactivate audio session
        do {
            try audioSession?.setActive(false)
        } catch {
            print("Failed to deactivate audio session: \(error)")
        }
        
        isInitialized = false
        print("macOS media control disposed")
    }
    
    private func sendPlatformError(code: String, message: String) {
        let errorData: [String: Any] = [
            "code": code,
            "error": message,
            "platform": "macos"
        ]
        channel?.invokeMethod("onPlatformError", arguments: errorData)
    }
    
    private func handlePlay() {
        guard let player = audioPlayer else {
            playbackState = "stopped"
            sendMediaStateUpdate()
            return
        }
        
        if player.play() {
            playbackState = "playing"
            startPositionTimer()
            updateNowPlayingInfo()
        } else {
            playbackState = "stopped"
        }
        sendMediaStateUpdate()
    }
    
    private func handlePause() {
        audioPlayer?.pause()
        playbackState = "paused"
        stopPositionTimer()
        updateNowPlayingInfo()
        sendMediaStateUpdate()
    }
    
    private func handleStop() {
        audioPlayer?.stop()
        audioPlayer?.currentTime = 0
        position = 0
        playbackState = "stopped"
        stopPositionTimer()
        updateNowPlayingInfo()
        sendMediaStateUpdate()
    }
    
    private func handleNext() {
        // For now, just stop current track
        // In a full implementation, this would advance to next track in playlist
        handleStop()
    }
    
    private func handlePrevious() {
        // For now, just restart current track
        audioPlayer?.currentTime = 0
        position = 0
        updateNowPlayingInfo()
        sendMediaStateUpdate()
    }
    
    private func handleSetVolume(volume: Double) {
        self.volume = max(0.0, min(1.0, volume))
        audioPlayer?.volume = Float(self.volume)
        updateNowPlayingInfo()
        sendMediaStateUpdate()
    }
    
    private func handleSeek(to position: TimeInterval) {
        guard let player = audioPlayer else { return }
        
        let seekPosition = max(0, min(position, player.duration))
        player.currentTime = seekPosition
        self.position = seekPosition
        updateNowPlayingInfo()
        sendMediaStateUpdate()
    }
    
    private func handleLoadTrack(trackData: [String: Any], result: @escaping FlutterResult) {
        guard let assetPath = trackData["assetPath"] as? String else {
            result(FlutterError(code: "INVALID_TRACK", message: "No asset path provided", details: nil))
            return
        }
        
        // Load audio file from bundle
        guard let url = Bundle.main.url(forResource: assetPath, withExtension: nil) else {
            result(FlutterError(code: "FILE_NOT_FOUND", message: "Audio file not found: \(assetPath)", details: nil))
            return
        }
        
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.prepareToPlay()
            audioPlayer?.volume = Float(volume)
            
            currentTrack = trackData
            duration = audioPlayer?.duration ?? 0
            position = 0
            playbackState = "stopped"
            
            updateNowPlayingInfo()
            sendMediaStateUpdate()
            result(nil)
        } catch {
            result(FlutterError(code: "LOAD_FAILED", message: "Failed to load audio: \(error.localizedDescription)", details: nil))
        }
    }
    
    private func startPositionTimer() {
        stopPositionTimer()
        positionTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.updatePosition()
        }
    }
    
    private func stopPositionTimer() {
        positionTimer?.invalidate()
        positionTimer = nil
    }
    
    private func updatePosition() {
        guard let player = audioPlayer else { return }
        position = player.currentTime
        
        // Check if playback finished
        if !player.isPlaying && playbackState == "playing" {
            playbackState = "stopped"
            position = 0
            stopPositionTimer()
        }
        
        sendMediaStateUpdate()
    }
    
    private func updateNowPlayingInfo() {
        guard let track = currentTrack else { return }
        
        var nowPlayingInfo: [String: Any] = [:]
        
        if let title = track["title"] as? String {
            nowPlayingInfo[MPMediaItemPropertyTitle] = title
        }
        
        if let artist = track["artist"] as? String {
            nowPlayingInfo[MPMediaItemPropertyArtist] = artist
        }
        
        if let album = track["album"] as? String {
            nowPlayingInfo[MPMediaItemPropertyAlbumTitle] = album
        }
        
        nowPlayingInfo[MPMediaItemPropertyPlaybackDuration] = duration
        nowPlayingInfo[MPNowPlayingInfoPropertyElapsedPlaybackTime] = position
        nowPlayingInfo[MPNowPlayingInfoPropertyPlaybackRate] = playbackState == "playing" ? 1.0 : 0.0
        
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nowPlayingInfo
    }
    
    private func sendMediaStateUpdate() {
        let state: [String: Any] = [
            "playbackState": playbackState,
            "volume": volume,
            "position": Int(position * 1000),
            "duration": Int(duration * 1000),
            "isShuffleEnabled": false,
            "isRepeatEnabled": false,
            "currentTrack": currentTrack as Any
        ]
        
        channel?.invokeMethod("onMediaStateChanged", arguments: state)
    }
}