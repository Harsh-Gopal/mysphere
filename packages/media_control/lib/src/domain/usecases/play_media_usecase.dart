import 'package:core/core.dart' as core;
import '../repositories/media_repository.dart';
import '../../exceptions/media_control_exceptions.dart';

/// Use case for playing media
class PlayMediaUseCase {
  const PlayMediaUseCase(this._repository);

  final MediaRepository _repository;

  /// Play media on the current device
  Future<void> call() async {
    try {
      core.AppLogger.debug('Starting media playback');
      
      final currentState = await _repository.getCurrentMediaState();
      if (currentState.isPlaying) {
        core.AppLogger.warning('Media is already playing');
        return;
      }

      await _repository.play();
      core.AppLogger.info('Media playback started successfully');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to play media', e, stackTrace);
      throw MediaControlException('Failed to play media: $e', e);
    }
  }

  /// Play media and sync to other devices
  Future<void> playAndSync() async {
    try {
      await call();
      await _repository.syncMediaAction(core.MediaAction.play);
      core.AppLogger.info('Media play action synced to other devices');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to play and sync media', e, stackTrace);
      throw MediaControlException('Failed to play and sync media: $e', e);
    }
  }
}