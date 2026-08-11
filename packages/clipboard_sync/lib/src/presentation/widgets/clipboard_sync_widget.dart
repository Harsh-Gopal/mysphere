import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/clipboard_provider.dart';

/// Widget demonstrating clipboard sync functionality
class ClipboardSyncWidget extends ConsumerWidget {
  const ClipboardSyncWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clipboardState = ref.watch(clipboardControllerProvider);
    final clipboardStream = ref.watch(clipboardStreamProvider);
    final clipboardHistory = ref.watch(clipboardHistoryProvider);
    final currentClipboard = ref.watch(currentClipboardProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Clipboard Sync'),
        actions: [
          IconButton(
            icon: Icon(
              clipboardState.isMonitoring ? Icons.stop : Icons.play_arrow,
            ),
            onPressed: clipboardState.isLoading ? null : () {
              final controller = ref.read(clipboardControllerProvider.notifier);
              if (clipboardState.isMonitoring) {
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
                          clipboardState.isMonitoring 
                              ? Icons.sync 
                              : Icons.sync_disabled,
                          color: clipboardState.isMonitoring 
                              ? Colors.green 
                              : Colors.grey,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          clipboardState.isMonitoring 
                              ? 'Monitoring Active' 
                              : 'Monitoring Stopped',
                        ),
                      ],
                    ),
                    if (clipboardState.isLoading) ...[
                      const SizedBox(height: 8),
                      const LinearProgressIndicator(),
                    ],
                    if (clipboardState.error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        clipboardState.error!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Current Clipboard
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current Clipboard',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    currentClipboard.when(
                      data: (content) => content != null
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  content.content,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'From: ${content.deviceId} • ${_formatTime(content.timestamp)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            )
                          : const Text('No clipboard content'),
                      loading: () => const CircularProgressIndicator(),
                      error: (error, _) => Text('Error: $error'),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: clipboardState.isLoading ? null : () {
                      ref.read(clipboardControllerProvider.notifier)
                          .syncCurrentClipboard();
                    },
                    icon: const Icon(Icons.sync),
                    label: const Text('Sync Now'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: clipboardState.isLoading ? null : () {
                      _showSetClipboardDialog(context, ref);
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text('Set Clipboard'),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Live Stream
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Live Clipboard Stream',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          TextButton(
                            onPressed: () {
                              ref.read(clipboardControllerProvider.notifier)
                                  .clearHistory();
                            },
                            child: const Text('Clear History'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: clipboardStream.when(
                          data: (content) => ListView(
                            children: [
                              _buildClipboardItem(context, content),
                              // Show history below current item
                              clipboardHistory.when(
                                data: (history) => Column(
                                  children: history
                                      .map((item) => _buildClipboardItem(context, item))
                                      .toList(),
                                ),
                                loading: () => const Center(
                                  child: CircularProgressIndicator(),
                                ),
                                error: (error, _) => Text('History error: $error'),
                              ),
                            ],
                          ),
                          loading: () => const Center(
                            child: Text('Waiting for clipboard changes...'),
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

  Widget _buildClipboardItem(BuildContext context, dynamic content) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(
          content.content,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          'From: ${content.deviceId} • ${_formatTime(content.timestamp)}',
        ),
        leading: Icon(
          content.type == 'text' ? Icons.text_fields : Icons.image,
        ),
        trailing: IconButton(
          icon: const Icon(Icons.copy),
          onPressed: () {
            // Copy to clipboard
            // In real app, this would use platform clipboard
          },
        ),
      ),
    );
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

  void _showSetClipboardDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set Clipboard'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter text to set in clipboard',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                ref.read(clipboardControllerProvider.notifier)
                    .setClipboard(controller.text);
                Navigator.of(context).pop();
              }
            },
            child: const Text('Set'),
          ),
        ],
      ),
    );
  }
}