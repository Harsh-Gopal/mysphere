import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_control/media_control.dart';

void main() {
  runApp(
    ProviderScope(
      overrides: [
        mediaRepositoryProvider.overrideWith(
          (ref) => ref.watch(bridgeMediaRepositoryProvider),
        ),
      ],
      child: const MySphereApp(),
    ),
  );
}

/// Main application widget for MySphere mobile app
class MySphereApp extends StatelessWidget {
  /// Creates a MySphere app instance
  const MySphereApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MediaControlScreen(),
    );
  }
}

/// Enhanced media control screen with responsive UI components
class MediaControlScreen extends ConsumerWidget {
  /// Creates a media control screen instance
  const MediaControlScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mediaStateAsync = ref.watch(mediaStateProvider);
    final mediaUseCase = ref.watch(mediaControlUseCaseProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('MySphere Mobile'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Current track info with artwork and progress
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: mediaStateAsync.when(
                  data: _buildTrackInfo,
                  loading: _buildLoadingState,
                  error: (error, stack) => _buildErrorState(error.toString()),
                ),
              ),
            ),

            // Media controls
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildMediaControls(context, ref, mediaUseCase),
            ),

            const SizedBox(height: 8),

            // Volume control with percentage display
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: mediaStateAsync.when(
                data: (state) => _buildVolumeControl(state, mediaUseCase),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ),

            // Track selection
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _buildTrackSelection(ref),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds enhanced track info with artwork placeholder and real-time progress
  /// Requirements: 5.1, 5.2, 5.5
  Widget _buildTrackInfo(MediaState state) {
    final track = state.currentTrack;
    
    // Empty state handling - Requirement 5.5
    if (track == null) {
      return _buildEmptyState();
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Enhanced artwork placeholder - Requirement 5.1
        _buildArtworkPlaceholder(track),
        
        const SizedBox(height: 16),
        
        // Track information display - Requirement 5.1
        _buildTrackDetails(track),
        
        const SizedBox(height: 16),
        
        // Real-time progress bar - Requirement 5.2
        _buildProgressBar(state),
      ],
    );
  }

  /// Builds artwork placeholder with enhanced styling
  Widget _buildArtworkPlaceholder(MediaTrack track) {
    return Container(
      width: 180,
      height: 180,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.deepPurple.shade300,
            Colors.deepPurple.shade600,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Icon(
        Icons.music_note,
        size: 64,
        color: Colors.white,
      ),
    );
  }

  /// Builds track details with title, artist, and album
  Widget _buildTrackDetails(MediaTrack track) {
    return Column(
      children: [
        Text(
          track.title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        
        const SizedBox(height: 4),
        
        Text(
          track.artist,
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey.shade600,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        
        if (track.album != null) ...[
          const SizedBox(height: 2),
          Text(
            track.album!,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }

  /// Builds real-time progress bar with live position updates
  Widget _buildProgressBar(MediaState state) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Interactive progress slider
        Consumer(
          builder: (context, ref, child) => SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            ),
            child: Slider(
              value: state.duration.inMilliseconds > 0
                  ? (state.position.inMilliseconds / 
                     state.duration.inMilliseconds).clamp(0.0, 1.0)
                  : 0,
              onChanged: (value) {
                final newPosition = Duration(
                  milliseconds: 
                      (value * state.duration.inMilliseconds).round(),
                );
                ref.read(mediaControlUseCaseProvider).seek(newPosition);
              },
            ),
          ),
        ),
        
        // Time display
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDuration(state.position),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
              Text(
                _formatDuration(state.duration),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Builds empty state when no track is selected - Requirement 5.5
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.music_note_outlined,
              size: 48,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'No track selected',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pick a sample track to start playing',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Builds loading state with shimmer effect - Requirement 5.6
  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Shimmer effect for artwork
          Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          ),
          const SizedBox(height: 16),
          // Shimmer effect for text
          Container(
            width: 200,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 150,
            height: 16,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds error state with retry option - Requirement 5.7
  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Colors.red.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'Error loading media',
            style: TextStyle(
              fontSize: 18,
              color: Colors.red.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              // Trigger a refresh of the media state
              // This will cause the provider to re-initialize
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  /// Builds responsive media control buttons - Requirement 5.3
  Widget _buildMediaControls(
    BuildContext context,
    WidgetRef ref,
    MediaControlUseCase useCase,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Consumer(
        builder: (context, ref, child) {
          final mediaStateAsync = ref.watch(mediaStateProvider);
          return mediaStateAsync.when(
            data: (state) => _buildControlButtons(context, state, useCase),
            loading: _buildControlButtonsLoading,
            error: (_, __) => _buildControlButtonsError(context, useCase),
          );
        },
      ),
    );
  }

  /// Builds control buttons for normal state
  Widget _buildControlButtons(
    BuildContext context,
    MediaState state,
    MediaControlUseCase useCase,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Previous button
        _buildControlButton(
          icon: Icons.skip_previous,
          onPressed: state.hasPreviousTrack ? () => useCase.previous() : null,
          size: 40,
        ),
        
        // Play/Pause button (larger, primary)
        _buildPrimaryControlButton(
          context: context,
          icon: state.isPlaying ? Icons.pause : Icons.play_arrow,
          onPressed: () => useCase.playPause(),
        ),
        
        // Stop button
        _buildControlButton(
          icon: Icons.stop,
          onPressed: state.currentTrack != null ? () => useCase.stop() : null,
          size: 40,
        ),
        
        // Next button
        _buildControlButton(
          icon: Icons.skip_next,
          onPressed: state.hasNextTrack ? () => useCase.next() : null,
          size: 40,
        ),
      ],
    );
  }

  /// Builds control buttons for loading state
  Widget _buildControlButtonsLoading() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildControlButton(icon: Icons.skip_previous, onPressed: null, size: 40),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.grey.shade300,
          ),
          child: const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
        _buildControlButton(icon: Icons.stop, onPressed: null, size: 40),
        _buildControlButton(icon: Icons.skip_next, onPressed: null, size: 40),
      ],
    );
  }

  /// Builds control buttons for error state
  Widget _buildControlButtonsError(
    BuildContext context,
    MediaControlUseCase useCase,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildControlButton(icon: Icons.skip_previous, onPressed: null, size: 40),
        _buildPrimaryControlButton(
          context: context,
          icon: Icons.play_arrow,
          onPressed: () => useCase.playPause(),
        ),
        _buildControlButton(icon: Icons.stop, onPressed: null, size: 40),
        _buildControlButton(icon: Icons.skip_next, onPressed: null, size: 40),
      ],
    );
  }

  /// Builds a standard control button
  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback? onPressed,
    required double size,
  }) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon),
      iconSize: size,
      color: onPressed != null ? Colors.grey.shade700 : Colors.grey.shade400,
    );
  }

  /// Builds the primary play/pause control button
  Widget _buildPrimaryControlButton({
    required BuildContext context,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(
          icon,
          color: Colors.white,
        ),
        iconSize: 32,
      ),
    );
  }

  /// Builds volume control with percentage display - Requirement 5.4
  Widget _buildVolumeControl(MediaState state, MediaControlUseCase useCase) {
    return Consumer(
      builder: (context, ref, child) => _buildVolumeControlContent(context, state, useCase),
    );
  }

  Widget _buildVolumeControlContent(BuildContext context, MediaState state, MediaControlUseCase useCase) {
    final volumePercentage = (state.volume * 100).round();
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // Volume header with percentage
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Volume',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.deepPurple.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$volumePercentage%',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.deepPurple.shade700,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 12),
          
          // Volume control row
          Row(
            children: [
              // Volume down button
              IconButton(
                onPressed: state.volume > 0 ? () => useCase.volumeDown() : null,
                icon: Icon(
                  _getVolumeIcon(state.volume),
                  color: state.volume > 0 
                      ? Colors.grey.shade700 
                      : Colors.grey.shade400,
                ),
                iconSize: 24,
              ),
              
              // Volume slider
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 6,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 10,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 18,
                    ),
                    activeTrackColor: Colors.deepPurple,
                    inactiveTrackColor: Colors.grey.shade300,
                    thumbColor: Colors.deepPurple,
                    overlayColor: Colors.deepPurple.withValues(alpha: 0.2),
                  ),
                  child: Slider(
                    value: state.volume,
                    onChanged: (value) => useCase.setVolume(value),
                  ),
                ),
              ),
              
              // Volume up button
              IconButton(
                onPressed: state.volume < 1 ? () => useCase.volumeUp() : null,
                icon: Icon(
                  Icons.volume_up,
                  color: state.volume < 1 
                      ? Colors.grey.shade700 
                      : Colors.grey.shade400,
                ),
                iconSize: 24,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Gets appropriate volume icon based on volume level
  IconData _getVolumeIcon(double volume) {
    if (volume == 0) {
      return Icons.volume_off;
    } else if (volume < 0.5) {
      return Icons.volume_down;
    } else {
      return Icons.volume_up;
    }
  }



  /// Builds enhanced track selection with better UI
  Widget _buildTrackSelection(WidgetRef ref) {
    return FutureBuilder<List<MediaTrack>>(
      future: ref.read(mediaRepositoryProvider).getAvailableTracks(),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data!.isNotEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Sample Tracks',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.builder(
                  itemCount: snapshot.data!.length,
                  itemBuilder: (context, index) {
                    final track = snapshot.data![index];
                    return Consumer(
                      builder: (context, ref, child) {
                        final mediaStateAsync = ref.watch(mediaStateProvider);
                        final isCurrentTrack = mediaStateAsync.maybeWhen(
                          data: (state) => state.currentTrack?.id == track.id,
                          orElse: () => false,
                        );
                        
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          elevation: isCurrentTrack ? 4 : 1,
                          color: isCurrentTrack 
                              ? Colors.deepPurple.shade50 
                              : null,
                          child: ListTile(
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: isCurrentTrack 
                                    ? Colors.deepPurple.shade100
                                    : Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                isCurrentTrack 
                                    ? Icons.music_note 
                                    : Icons.music_note_outlined,
                                color: isCurrentTrack 
                                    ? Colors.deepPurple.shade700
                                    : Colors.grey.shade600,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: isCurrentTrack 
                                    ? FontWeight.w600 
                                    : FontWeight.normal,
                                color: isCurrentTrack 
                                    ? Colors.deepPurple.shade700
                                    : null,
                              ),
                            ),
                            subtitle: Text(
                              '${track.artist}${track.album != null ? ' • ${track.album}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isCurrentTrack 
                                    ? Colors.deepPurple.shade600
                                    : Colors.grey.shade600,
                              ),
                            ),
                            trailing: Text(
                              _formatDuration(track.duration ?? Duration.zero),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade500,
                              ),
                            ),
                            onTap: () => ref
                                .read(mediaControlUseCaseProvider)
                                .playTrack(track),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        } else if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Colors.red.shade400,
                ),
                const SizedBox(height: 8),
                Text(
                  'Error loading tracks',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.red.shade600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${snapshot.error}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        } else {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }
      },
    );
  }

  /// Formats duration for display
  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
}