import 'package:core/core.dart';
import '../entities/media_state.dart';
import '../repositories/media_repository.dart';
import '../../exceptions/media_control_exceptions.dart';

/// Use case for skipping to next track
class NextTrackUseCase {
  const NextTrackUseCase(this._repository);

  final MediaRepository _repository;

  /// Skip to next track on the current device
  Future<void> call() async {
    try {
      AppLogger.debug('Skipping to next track');
      
      await _repository.next();
      AppLogger.info('Skipped to next track successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to skip to next track', e, stackTrace);
      throw MediaControlException('Failed to skip to next track: $e', e);
    }
  }

  /// Skip to next track and sync to other devices
  Future<void> nextAndSync() async {
    try {
      await call();
      await _repository.syncMediaAction(MediaAction.next);
      AppLogger.info('Next track action synced to other devices');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to skip to next track and sync', e, stackTrace);
      throw MediaControlException('Failed to skip to next track and sync: $e', e);
    }
  }
}