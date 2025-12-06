import 'package:flutter/material.dart';
import 'package:eachat/app/data/models/message_model.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:video_player/video_player.dart';
import 'package:audioplayers/audioplayers.dart';

class MessageBubble extends StatefulWidget {
  final MessageModel message;
  final bool isMe;
  final bool showAvatar;
  final bool showTime;
  final VoidCallback? onLongPress;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.showAvatar = true,
    this.showTime = true,
    this.onLongPress,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  VideoPlayerController? _videoController;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlayingAudio = false;

  @override
  void dispose() {
    _videoController?.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: widget.isMe ? 48 : 0,
        right: widget.isMe ? 0 : 48,
        bottom: 8,
      ),
      child: Column(
        crossAxisAlignment: widget.isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (widget.showTime)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: Text(
                  _formatDateTime(widget.message.createdAt),
                  style: context.textStyle(
                    FontSizeType.caption,
                    color: context.secondaryTextColor,
                    shadows: [],
                  ),
                ),
              ),
            ),
          Row(
            mainAxisAlignment: widget.isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!widget.isMe && widget.showAvatar)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                    backgroundImage: widget.message.sender.profile != null
                        ? CachedNetworkImageProvider(widget.message.sender.profile!)
                        : null,
                    child: widget.message.sender.profile == null
                        ? Text(
                            widget.message.sender.username[0].toUpperCase(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppThemeSystem.primaryColor,
                            ),
                          )
                        : null,
                  ),
                ),
              if (!widget.isMe && !widget.showAvatar)
                const SizedBox(width: 40),
              
              Flexible(
                child: GestureDetector(
                  onLongPress: widget.onLongPress,
                  child: Container(
                    padding: widget.message.media.isNotEmpty
                        ? const EdgeInsets.all(4)
                        : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: widget.isMe
                          ? AppThemeSystem.primaryColor
                          : Theme.of(context).brightness == Brightness.dark
                              ? Colors.grey[800]
                              : Colors.grey[200],
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(widget.isMe ? 16 : 4),
                        bottomRight: Radius.circular(widget.isMe ? 4 : 16),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.message.media.isNotEmpty)
                          _buildMediaContent(context),
                        if (widget.message.contentMessage.isNotEmpty)
                          Padding(
                            padding: widget.message.media.isNotEmpty
                                ? const EdgeInsets.all(8)
                                : EdgeInsets.zero,
                            child: Text(
                              widget.message.contentMessage,
                              style: TextStyle(
                                color: widget.isMe 
                                    ? Colors.white 
                                    : context.primaryTextColor,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formatTime(widget.message.createdAt),
                              style: TextStyle(
                                fontSize: 11,
                                color: widget.isMe
                                    ? Colors.white.withValues(alpha: 0.7)
                                    : context.secondaryTextColor,
                              ),
                            ),
                            if (widget.isMe) ...[
                              const SizedBox(width: 4),
                              Icon(
                                widget.message.isRead 
                                    ? Icons.done_all_rounded 
                                    : Icons.done_rounded,
                                size: 14,
                                color: widget.message.isRead
                                    ? Colors.blue[300]
                                    : Colors.white.withValues(alpha: 0.7),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMediaContent(BuildContext context) {
    final media = widget.message.media.first;
    
    switch (media.type) {
      case 'image':
        return _buildImageContent(media);
      case 'video':
        return _buildVideoContent(media);
      case 'audio':
        return _buildAudioContent(context, media);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildImageContent(MediaModel media) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 250,
          maxHeight: 300,
        ),
        child: CachedNetworkImage(
          imageUrl: 'http://localhost:8000/media/${media.url}', // Adjust base URL
          placeholder: (context, url) => Container(
            width: 200,
            height: 200,
            color: Colors.grey[300],
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          ),
          errorWidget: (context, url, error) => Container(
            width: 200,
            height: 200,
            color: Colors.grey[300],
            child: const Icon(Icons.error),
          ),
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Widget _buildVideoContent(MediaModel media) {
    _videoController ??= VideoPlayerController.network(
        'http://localhost:8000/media/${media.url}', // Adjust base URL
      )..initialize().then((_) {
        setState(() {});
      });

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 250,
          maxHeight: 300,
        ),
        child: _videoController!.value.isInitialized
            ? Stack(
                alignment: Alignment.center,
                children: [
                  AspectRatio(
                    aspectRatio: _videoController!.value.aspectRatio,
                    child: VideoPlayer(_videoController!),
                  ),
                  IconButton(
                    icon: Icon(
                      _videoController!.value.isPlaying 
                          ? Icons.pause_circle_filled 
                          : Icons.play_circle_filled,
                      size: 48,
                      color: Colors.white,
                    ),
                    onPressed: () {
                      setState(() {
                        _videoController!.value.isPlaying
                            ? _videoController!.pause()
                            : _videoController!.play();
                      });
                    },
                  ),
                ],
              )
            : Container(
                width: 250,
                height: 200,
                color: Colors.grey[300],
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              ),
      ),
    );
  }

  Widget _buildAudioContent(BuildContext context, MediaModel media) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: widget.isMe
            ? Colors.white.withValues(alpha: 0.2)
            : Colors.black.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(
              _isPlayingAudio ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: widget.isMe ? Colors.white : context.primaryTextColor,
            ),
            onPressed: () async {
              if (_isPlayingAudio) {
                await _audioPlayer.pause();
              } else {
                await _audioPlayer.play(
                  UrlSource('http://localhost:8000/media/${media.url}'), // Adjust base URL
                );
              }
              setState(() {
                _isPlayingAudio = !_isPlayingAudio;
              });
            },
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Audio Message',
                style: TextStyle(
                  color: widget.isMe ? Colors.white : context.primaryTextColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              Text(
                '0:00', // You can implement duration tracking
                style: TextStyle(
                  color: widget.isMe
                      ? Colors.white.withValues(alpha: 0.7)
                      : context.secondaryTextColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    return DateFormat('HH:mm').format(dateTime);
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inDays == 0) {
      return 'Aujourd\'hui';
    } else if (difference.inDays == 1) {
      return 'Hier';
    } else if (difference.inDays < 7) {
      return DateFormat('EEEE', 'fr').format(dateTime);
    } else {
      return DateFormat('dd MMMM yyyy', 'fr').format(dateTime);
    }
  }
}