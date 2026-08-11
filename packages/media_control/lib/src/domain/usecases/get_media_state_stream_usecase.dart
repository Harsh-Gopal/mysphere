import 'package:core/core.dart';
import '../entities/media_state.dart';
import '../repositories/media_repository.dart';
import '../../exceptions/media_control_exceptions.dart';

/// Use case for getting media state stream
class GetMediaStateStreamUseCase {
  const GetMediaStateStreamUseCase(this._repository);

  final MediaRepository _repository;

  /// Get stream of media state changes from all devices
  Stream<MediaState> call() {
    AppLogger.debug('Starting media state stream');
    return _repository.mediaStateStream.handleError((error, stackTrace) {
      AppLogger.error('Error in media state stream', error, stackTrace);
      throw MediaControlException('Media state stream error: $error', error);
    });
  }

  /// Start monitoring media state changes
  Future<void> startMonitoring() async {
    try {
      AppLogger.info('Starting media state monitoring');
      await _repository.startMonitoring();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to start media state monitoring', e, stackTrace);
      throw MediaControlException('Failed to start media state monitoring: $e', e);
    }
  }

  /// Stop monitoring media state changes
  Future<void> stopMonitoring() async {
    try {
      AppLogger.info('Stopping media state monitoring');
      await _repository.stopMonitoring();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to stop media state monitoring', e, stackTrace);
      throw MediaControlException('Failed to stop media state monitoring: $e', e);
    }
  }
}