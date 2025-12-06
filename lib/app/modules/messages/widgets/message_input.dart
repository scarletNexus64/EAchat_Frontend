import 'package:flutter/material.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'dart:async';

class MessageInput extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback? onImageTap;
  final VoidCallback? onVideoTap;
  final VoidCallback? onAudioTap;
  final Function(bool)? onTypingChanged;

  const MessageInput({
    super.key,
    required this.controller,
    required this.onSend,
    this.onImageTap,
    this.onVideoTap,
    this.onAudioTap,
    this.onTypingChanged,
  });

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  bool _isTyping = false;
  Timer? _typingTimer;
  bool _showAttachmentOptions = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _typingTimer?.cancel();
    super.dispose();
  }

  void _onTextChanged() {
    final hasText = widget.controller.text.isNotEmpty;
    
    if (hasText && !_isTyping) {
      _isTyping = true;
      widget.onTypingChanged?.call(true);
    }
    
    _typingTimer?.cancel();
    
    if (hasText) {
      _typingTimer = Timer(const Duration(seconds: 3), () {
        if (_isTyping) {
          _isTyping = false;
          widget.onTypingChanged?.call(false);
        }
      });
    } else if (_isTyping) {
      _isTyping = false;
      widget.onTypingChanged?.call(false);
    }
    
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: context.backgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          children: [
            if (_showAttachmentOptions)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildAttachmentOption(
                      icon: Icons.photo_rounded,
                      label: 'Photo',
                      onTap: () {
                        widget.onImageTap?.call();
                        setState(() => _showAttachmentOptions = false);
                      },
                    ),
                    _buildAttachmentOption(
                      icon: Icons.videocam_rounded,
                      label: 'Vidéo',
                      onTap: () {
                        widget.onVideoTap?.call();
                        setState(() => _showAttachmentOptions = false);
                      },
                    ),
                    _buildAttachmentOption(
                      icon: Icons.mic_rounded,
                      label: 'Audio',
                      onTap: () {
                        widget.onAudioTap?.call();
                        setState(() => _showAttachmentOptions = false);
                      },
                    ),
                    _buildAttachmentOption(
                      icon: Icons.location_on_rounded,
                      label: 'Position',
                      onTap: () {
                        // Implement location sharing
                        setState(() => _showAttachmentOptions = false);
                      },
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                IconButton(
                  icon: AnimatedRotation(
                    turns: _showAttachmentOptions ? 0.125 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.add_circle_rounded,
                      color: AppThemeSystem.primaryColor,
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _showAttachmentOptions = !_showAttachmentOptions;
                    });
                  },
                ),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.grey[800]
                          : Colors.grey[100],
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: widget.controller,
                            maxLines: 5,
                            minLines: 1,
                            decoration: InputDecoration(
                              hintText: 'Écrivez un message...',
                              hintStyle: TextStyle(
                                color: context.secondaryTextColor,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                            ),
                            style: TextStyle(
                              color: context.primaryTextColor,
                            ),
                            textCapitalization: TextCapitalization.sentences,
                            onSubmitted: (_) {
                              if (widget.controller.text.trim().isNotEmpty) {
                                widget.onSend();
                              }
                            },
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.emoji_emotions_outlined,
                            color: context.secondaryTextColor,
                          ),
                          onPressed: () {
                            // Implement emoji picker
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  child: widget.controller.text.trim().isNotEmpty
                      ? CircleAvatar(
                          radius: 20,
                          backgroundColor: AppThemeSystem.primaryColor,
                          child: IconButton(
                            icon: const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            onPressed: widget.onSend,
                            padding: EdgeInsets.zero,
                          ),
                        )
                      : CircleAvatar(
                          radius: 20,
                          backgroundColor: AppThemeSystem.primaryColor,
                          child: IconButton(
                            icon: const Icon(
                              Icons.mic_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            onPressed: () {
                              // Implement voice recording
                              widget.onAudioTap?.call();
                            },
                            padding: EdgeInsets.zero,
                          ),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
              child: Icon(
                icon,
                color: AppThemeSystem.primaryColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: context.textStyle(
                FontSizeType.caption,
                color: context.secondaryTextColor,
                shadows: [],
              ),
            ),
          ],
        ),
      ),
    );
  }
}