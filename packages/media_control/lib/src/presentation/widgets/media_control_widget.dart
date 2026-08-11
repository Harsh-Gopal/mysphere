import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/media_provider.dart';

/// Widget demonstrating media control functionality
class MediaControlWidget extends ConsumerWidget {
  const MediaControlWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllerState = ref.watch(mediaControllerProvider);
    final mediaStateStream = ref.watch(mediaStateStreamProvider);
    final currentMediaState = ref.watch(currentMediaStateProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Media Control'),
        actions: [
          IconButton(
            icon: Icon(
              controllerState.isMonitoring ? Icons.stop : Icons.play_arrow,
            ),
            onPressed: controllerState.isLoading ? null : () {
              final controller = ref.read(mediaControllerProvider.notifier);
              if (controllerState.isMonitoring) {
                controller.stopMonitoring();
              } else {
                controller.startMonitoring();
              }
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Status',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          controllerState.isMonitoring 
                              ? Icons.radio_button_checked 
                              : Icons.radio_button_unchecked,
                          color: controllerState.isMonitoring 
                              ? Colors.green 
                              : Colors.grey,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          controllerState.isMonitoring 
                              ? 'Monitoring Active' 
                              : 'Monitoring Stopped',
                        ),
                      ],
                    ),
                    if (controllerState.isLoading) ...[
                      const SizedBox(height: 8),
                      const LinearProgressIndicator(),
                    ],
                    if (controllerState.error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        controllerState.error!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Current Media State
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Now Playing',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    currentMediaState.when(
                      data: (mediaState) => _buildMediaInfo(context, mediaState),
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (error, _) => Text('Error: $error'),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Media Controls
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Controls',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    _buildMediaControls(context, ref, controllerState),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Live Media Stream
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live Media Stream',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: mediaStateStream.when(
                          data: (mediaState) => _buildMediaStreamItem(context, mediaState),
                          loading: () => const Center(
                            child: Text('Waiting for media changes...'),
                          ),
                          error: (error, _) => Center(
                            child: Text('Stream error: $error'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaInfo(BuildContext context, dynamic mediaState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              mediaState.isPlaying ? Icons.play_arrow : Icons.pause,
              size: 32,
              color: mediaState.isPlaying ? Colors.green : Colors.grey,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mediaState.trackTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    mediaState.artist,
                    style: Theme.of(context).textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Progress bar
        Column(
          children: [
            LinearProgressIndicator(
              value: mediaState.duration.inMilliseconds > 0
                  ? mediaState.position.inMilliseconds / mediaState.duration.inMilliseconds
                  : 0.0,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatDuration(mediaState.position),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  _formatDuration(mediaState.duration),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Device: ${mediaState.deviceId}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildMediaControls(BuildContext context, WidgetRef ref, dynamic controllerState) {
    final controller = ref.read(mediaControllerProvider.notifier);
    final isLoading = controllerState.isLoading;

    return Column(
      children: [
        // Playback controls
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              onPressed: isLoading ? null : () => controller.previous(),
              icon: const Icon(Icons.skip_previous),
              iconSize: 32,
            ),
            IconButton(
              onPressed: isLoading ? null : () => controller.pause(),
              icon: const Icon(Icons.pause),
              iconSize: 40,
            ),
            IconButton(
              onPressed: isLoading ? null : () => controller.play(),
              icon: const Icon(Icons.play_arrow),
              iconSize: 40,
            ),
            IconButton(
              onPressed: isLoading ? null : () => controller.next(),
              icon: const Icon(Icons.skip_next),
              iconSize: 32,
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Volume control
        Row(
          children: [
            const Icon(Icons.volume_down),
            Expanded(
              child: Slider(
                value: 0.5, // TODO: Get from current media state
                onChanged: isLoading ? null : (value) {
                  controller.setVolume(value);
                },
                min: 0.0,
                max: 1.0,
              ),
            ),
            const Icon(Icons.volume_up),
          ],
        ),
      ],
    );
  }

  Widget _buildMediaStreamItem(BuildContext context, dynamic mediaState) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          mediaState.isPlaying ? Icons.play_arrow : Icons.pause,
          color: mediaState.isPlaying ? Colors.green : Colors.grey,
        ),
        title: Text(
          mediaState.trackTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(mediaState.artist),
            Text(
              'Device: ${mediaState.deviceId} • ${_formatTime(mediaState.lastUpdated)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        trailing: Text(
          '${(mediaState.volume * 100).round()}%',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);
    
    if (diff.inMinutes < 1) {
      return 'Just now';
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inDays < 1) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }
}