import 'package:core/core.dart';
import '../entities/media_state.dart';
import '../repositories/media_repository.dart';
import '../../exceptions/media_control_exceptions.dart';

/// Use case for pausing media
class PauseMediaUseCase {
  const PauseMediaUseCase(this._repository);

  final MediaRepository _repository;

  /// Pause media on the current device
  Future<void> call() async {
    try {
      AppLogger.debug('Pausing media playback');
      
      final currentState = await _repository.getCurrentMediaState();
      if (!currentState.isPlaying) {
        AppLogger.warning('Media is already paused');
        return;
      }

      await _repository.pause();
      AppLogger.info('Media playback paused successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to pause media', e, stackTrace);
      throw MediaControlException('Failed to pause media: $e', e);
    }
  }

  /// Pause media and sync to other devices
  Future<void> pauseAndSync() async {
    try {
      await call();
      await _repository.syncMediaAction(MediaAction.pause);
      AppLogger.info('Media pause action synced to other devices');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to pause and sync media', e, stackTrace);
      throw MediaControlException('Failed to pause and sync media: $e', e);
    }
  }
}