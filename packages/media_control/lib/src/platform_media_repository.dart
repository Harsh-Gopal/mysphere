import 'package:core/core.dart';
import 'platform_channels/media_control_channel.dart';

class PlatformMediaRepository implements MediaRepository {
  PlatformMediaRepository() {
    MediaControlChannel.initialize();
  }

  @override
  Stream<MediaState> get mediaStateStream => MediaControlChannel.stateStream;

  @override
  MediaState get currentState => MediaControlChannel.currentState;

  @override
  Future<void> play() => MediaControlChannel.play();

  @override
  Future<void> pause() => MediaControlChannel.pause();

  @override
  Future<void> stop() => MediaControlChannel.stop();

  @override
  Future<void> next() => MediaControlChannel.next();

  @override
  Future<void> previous() => MediaControlChannel.previous();

  @override
  Future<void> setVolume(double volume) => MediaControlChannel.setVolume(volume);

  @override
  Future<void> seek(Duration position) => MediaControlChannel.seek(position);

  @override
  Future<void> toggleShuffle() => MediaControlChannel.toggleShuffle();

  @override
  Future<void> toggleRepeat() => MediaControlChannel.toggleRepeat();

  @override
  Future<List<MediaTrack>> getAvailableTracks() async {
    // Return sample tracks that are available in assets
    return [
      MediaTrack.fromAsset(
        assetPath: 'assets/sample_music/Janiye.mp3',
        title: 'Janiye',
        artist: 'Unknown Artist',
      ),
      MediaTrack.fromAsset(
        assetPath: 'assets/sample_music/Naina.mp3',
        title: 'Naina',
        artist: 'Unknown Artist',
      ),
      MediaTrack.fromAsset(
        assetPath: 'assets/sample_music/SIRRA.mp3',
        title: 'SIRRA',
        artist: 'Unknown Artist',
      ),
      MediaTrack.fromAsset(
        assetPath: 'assets/sample_music/track2.mp3',
        title: 'Track 2',
        artist: 'Unknown Artist',
      ),
      MediaTrack.fromAsset(
        assetPath: 'assets/sample_music/track3.mp3',
        title: 'Track 3',
        artist: 'Unknown Artist',
      ),
    ];
  }

  @override
  Future<void> playTrack(MediaTrack track) async {
    await MediaControlChannel.loadTrack(track);
    await play();
  }

  @override
  Future<void> loadPlaylist(List<MediaTrack> tracks, {int initialIndex = 0}) async {
    if (tracks.isNotEmpty && initialIndex < tracks.length) {
      await MediaControlChannel.loadTrack(tracks[initialIndex]);
    }
  }
}