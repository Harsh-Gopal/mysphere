import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../models/media_state.dart';

abstract class SyncService {
  Stream<MediaSyncEvent> get syncEventStream;
  Future<void> broadcastMediaState(MediaState state);
  Future<void> connect();
  Future<void> disconnect();
}

class MediaSyncEvent {
  const MediaSyncEvent({
    required this.type,
    required this.data,
    required this.deviceId,
    required this.timestamp,
  });

  final MediaSyncEventType type;
  final Map<String, dynamic> data;
  final String deviceId;
  final DateTime timestamp;

  factory MediaSyncEvent.fromJson(Map<String, dynamic> json) {
    return MediaSyncEvent(
      type: MediaSyncEventType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => MediaSyncEventType.unknown,
      ),
      data: json['data'] as Map<String, dynamic>,
      deviceId: json['deviceId'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.name,
      'data': data,
      'deviceId': deviceId,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}

enum MediaSyncEventType {
  play,
  pause,
  stop,
  next,
  previous,
  volumeChange,
  seek,
  trackChange,
  unknown,
}

class LocalNetworkSyncService implements SyncService {
  LocalNetworkSyncService({this.port = 8080});

  final int port;
  final StreamController<MediaSyncEvent> _eventController = 
      StreamController<MediaSyncEvent>.broadcast();
  
  HttpServer? _server;
  final List<WebSocket> _connectedClients = [];
  late final String _deviceId;

  @override
  Stream<MediaSyncEvent> get syncEventStream => _eventController.stream;

  @override
  Future<void> connect() async {
    _deviceId = _generateDeviceId();
    
    try {
      _server = await HttpServer.bind(InternetAddress.anyIPv4, port);
      print('🔗 Sync server started on port $port');
      
      _server!.transform(WebSocketTransformer()).listen(_handleWebSocket);
      
      // Also try to connect to other devices on the network
      _discoverAndConnectToPeers();
    } catch (e) {
      print('❌ Failed to start sync server: $e');
    }
  }

  @override
  Future<void> disconnect() async {
    for (final client in _connectedClients) {
      await client.close();
    }
    _connectedClients.clear();
    
    await _server?.close();
    _server = null;
    
    print('🔌 Sync server disconnected');
  }

  @override
  Future<void> broadcastMediaState(MediaState state) async {
    final event = MediaSyncEvent(
      type: _getEventTypeFromState(state),
      data: _serializeMediaState(state),
      deviceId: _deviceId,
      timestamp: DateTime.now(),
    );

    final message = jsonEncode(event.toJson());
    
    // Broadcast to all connected clients
    final deadClients = <WebSocket>[];
    for (final client in _connectedClients) {
      try {
        client.add(message);
      } catch (e) {
        print('❌ Failed to send to client: $e');
        deadClients.add(client);
      }
    }
    
    // Remove dead connections
    for (final client in deadClients) {
      _connectedClients.remove(client);
    }
  }

  void _handleWebSocket(WebSocket webSocket) {
    print('🤝 New client connected');
    _connectedClients.add(webSocket);
    
    webSocket.listen(
      (data) {
        try {
          final json = jsonDecode(data as String) as Map<String, dynamic>;
          final event = MediaSyncEvent.fromJson(json);
          
          // Don't echo back our own events
          if (event.deviceId != _deviceId) {
            _eventController.add(event);
          }
        } catch (e) {
          print('❌ Failed to parse sync event: $e');
        }
      },
      onDone: () {
        print('👋 Client disconnected');
        _connectedClients.remove(webSocket);
      },
      onError: (error) {
        print('❌ WebSocket error: $error');
        _connectedClients.remove(webSocket);
      },
    );
  }

  Future<void> _discoverAndConnectToPeers() async {
    // Simple peer discovery - try common local IPs
    final localIp = await _getLocalIpAddress();
    if (localIp == null) return;
    
    final subnet = localIp.substring(0, localIp.lastIndexOf('.'));
    
    // Try to connect to other devices on the same subnet
    for (int i = 1; i <= 254; i++) {
      final targetIp = '$subnet.$i';
      if (targetIp == localIp) continue; // Skip self
      
      _tryConnectToPeer(targetIp);
    }
  }

  Future<void> _tryConnectToPeer(String ip) async {
    try {
      final uri = Uri.parse('ws://$ip:$port');
      final webSocket = await WebSocket.connect(uri.toString())
          .timeout(const Duration(seconds: 2));
      
      print('🔗 Connected to peer: $ip');
      _connectedClients.add(webSocket);
      
      webSocket.listen(
        (data) {
          try {
            final json = jsonDecode(data as String) as Map<String, dynamic>;
            final event = MediaSyncEvent.fromJson(json);
            
            if (event.deviceId != _deviceId) {
              _eventController.add(event);
            }
          } catch (e) {
            print('❌ Failed to parse peer event: $e');
          }
        },
        onDone: () {
          _connectedClients.remove(webSocket);
        },
        onError: (error) {
          _connectedClients.remove(webSocket);
        },
      );
    } catch (e) {
      // Silently ignore connection failures during discovery
    }
  }

  Future<String?> _getLocalIpAddress() async {
    try {
      final interfaces = await NetworkInterface.list();
      for (final interface in interfaces) {
        for (final addr in interface.addresses) {
          if (addr.type == InternetAddressType.IPv4 && !addr.isLoopback) {
            return addr.address;
          }
        }
      }
    } catch (e) {
      print('❌ Failed to get local IP: $e');
    }
    return null;
  }

  String _generateDeviceId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = (timestamp % 10000).toString().padLeft(4, '0');
    final platform = Platform.isAndroid ? 'android' : 
                    Platform.isMacOS ? 'macos' : 
                    Platform.isWindows ? 'windows' : 'unknown';
    return '${platform}_$random';
  }

  MediaSyncEventType _getEventTypeFromState(MediaState state) {
    switch (state.playbackState) {
      case PlaybackState.playing:
        return MediaSyncEventType.play;
      case PlaybackState.paused:
        return MediaSyncEventType.pause;
      case PlaybackState.stopped:
        return MediaSyncEventType.stop;
      default:
        return MediaSyncEventType.unknown;
    }
  }

  Map<String, dynamic> _serializeMediaState(MediaState state) {
    return {
      'playbackState': state.playbackState.name,
      'volume': state.volume,
      'position': state.position.inMilliseconds,
      'duration': state.duration.inMilliseconds,
      'currentTrack': state.currentTrack != null ? {
        'id': state.currentTrack!.id,
        'title': state.currentTrack!.title,
        'artist': state.currentTrack!.artist,
        'album': state.currentTrack!.album,
      } : null,
    };
  }

  void dispose() {
    disconnect();
    _eventController.close();
  }
}