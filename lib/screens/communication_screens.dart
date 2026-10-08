import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/app_theme.dart';
import '../constants/supabase_config.dart';
import '../services/messaging_service.dart';
import '../services/notification_service.dart';

// ============================================================================
// MESSAGES
// Works in two modes: when Supabase is configured it loads real conversations
// via MessagingService; otherwise it falls back to the seeded demo list so the
// app stays fully usable in mock mode.
// ============================================================================

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key, this.initialContact});

  /// Optional contact to open a conversation with. When [professionalId] is
  /// provided (configured mode) a real conversation row is created/found;
  /// without it the screen falls back to demo behaviour.
  final Map<String, String>? initialContact;

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  bool get _useBackend => SupabaseConfig.isConfigured;

  bool _isLoading = false;
  String? _loadError;
  List<ConversationSummary> _liveConversations = [];
  List<_Conversation> _conversations = [];

  @override
  void initState() {
    super.initState();
    _conversations = [
      const _Conversation('John Kato', 'I am en route to your house now. See you soon!', '10:30 AM', 1, 'assets/images/avatar_john.png'),
      const _Conversation('Peter Ssempa', 'Thank you for booking! I will arrive tomorrow morning.', 'Yesterday', 0, 'assets/images/avatar_alex.png'),
    ];
    final contact = widget.initialContact;
    if (contact != null && !_conversations.any((item) => item.name == contact['name'])) {
      _conversations.insert(
        0,
        _Conversation(
          contact['name'] ?? 'Professional',
          'Start a conversation about your service request.',
          'Now',
          0,
          contact['avatar'] ?? 'assets/images/avatar_john.png',
        ),
      );
    }
    if (_useBackend) {
      _loadConversations();
    }
  }

  Future<void> _loadConversations() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final conversations = await context.read<MessagingService>().getConversations(userId: userId);
      if (!mounted) return;
      setState(() {
        _liveConversations = conversations;
        _isLoading = false;
      });
      // Open the pre-seeded contact directly once conversations are loaded
      final contact = widget.initialContact;
      if (contact != null && contact['professionalId'] != null) {
        _openLiveConversationWithProfessional(
          professionalId: contact['professionalId']!,
          displayName: contact['name'] ?? 'Professional',
          avatar: contact['avatar'],
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openLiveConversationWithProfessional({
    required String professionalId,
    required String displayName,
    String? avatar,
  }) async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null || !mounted) return;
    try {
      final conversationId = await context.read<MessagingService>().getOrCreateConversation(
            customerId: userId,
            professionalProfileId: professionalId,
          );
      if (!mounted) return;
      await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => _ChatScreen(
            title: displayName,
            avatarAsset: avatar,
            conversationId: conversationId,
            currentUserId: userId,
          ),
        ),
      );
      _loadConversations();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open conversation: $e')),
      );
    }
  }

  static String _formatTime(DateTime? time) {
    if (time == null) return '';
    final local = time.toLocal();
    final now = DateTime.now();
    if (now.difference(local).inDays >= 1) {
      return DateFormat('MMM d').format(local);
    }
    return DateFormat('h:mm a').format(local);
  }

  @override
  Widget build(BuildContext context) {
    final useLiveList = _useBackend && _liveConversations.isNotEmpty && !_isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Messages'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (_useBackend) await _loadConversations();
        },
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.containerPadding),
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: 'Search messages',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: BorderSide(color: AppColors.outlineVariant.withValues(alpha: .45)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: BorderSide(color: AppColors.outlineVariant.withValues(alpha: .45)),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Conversations', style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: AppSpacing.sm),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_loadError != null)
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.errorContainer,
                  borderRadius: BorderRadius.circular(AppRadius.defaultValue),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Could not load conversations.',
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.onErrorContainer, fontSize: 12),
                      ),
                    ),
                    TextButton(onPressed: _loadConversations, child: const Text('Retry')),
                  ],
                ),
              )
            else if (_useBackend && _liveConversations.isEmpty && widget.initialContact == null)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Center(
                  child: Text(
                    'No conversations yet. Message a professional from their profile.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.onSurfaceVariant),
                  ),
                ),
              )
            else ...[
              // Live conversations from Supabase
              if (useLiveList)
                ..._liveConversations.map((conversation) => _ConversationTile(
                      name: conversation.counterpartName,
                      preview: conversation.lastMessage ?? 'No messages yet',
                      time: _formatTime(conversation.lastMessageAt),
                      unread: conversation.unreadCount,
                      avatarUrl: conversation.counterpartImageUrl,
                      avatarAsset: 'assets/images/avatar_john.png',
                      onTap: () async {
                        final userId = Supabase.instance.client.auth.currentUser?.id;
                        if (userId == null) return;
                        await Navigator.of(context).push<String>(
                          MaterialPageRoute(
                            builder: (_) => _ChatScreen(
                              title: conversation.counterpartName,
                              avatarUrl: conversation.counterpartImageUrl,
                              avatarAsset: 'assets/images/avatar_john.png',
                              conversationId: conversation.conversationId,
                              currentUserId: userId,
                            ),
                          ),
                        );
                        _loadConversations();
                      },
                    )),
              // Seeded demo conversations (mock mode, or alongside an empty live list)
              if (!useLiveList)
                ..._conversations.map((conversation) => _ConversationTile(
                      name: conversation.name,
                      preview: conversation.preview,
                      time: conversation.time,
                      unread: conversation.unread,
                      avatarAsset: conversation.avatar,
                      onTap: () async {
                        final latestMessage = await Navigator.of(context).push<String>(
                          MaterialPageRoute(builder: (_) => _ChatScreen(title: conversation.name, avatarAsset: conversation.avatar)),
                        );
                        if (latestMessage != null && mounted) {
                          setState(() {
                            final index = _conversations.indexOf(conversation);
                            _conversations[index] = conversation.copyWith(preview: latestMessage, time: 'Now', unread: 0);
                          });
                        }
                      },
                    )),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChatScreen extends StatefulWidget {
  const _ChatScreen({
    required this.title,
    this.avatarAsset,
    this.avatarUrl,
    this.conversationId,
    this.currentUserId,
  });

  final String title;
  final String? avatarAsset;
  final String? avatarUrl;

  /// When set (configured mode) messages persist to Supabase and stream live.
  final String? conversationId;
  final String? currentUserId;

  bool get _isLive => conversationId != null && currentUserId != null;

  @override
  State<_ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<_ChatScreen> {
  final _controller = TextEditingController();
  StreamSubscription<dynamic>? _subscription;
  List<ChatMessage> _liveMessages = [];
  final List<_ChatMessage> _messages = [];

  @override
  void initState() {
    super.initState();
    if (widget._isLive) {
      _messages.addAll([
        _ChatMessage('Hello ${widget.title.split(' ').first}, I would like to confirm the service details.', false, '10:18 AM'),
      ]);
      _loadHistory();
      _subscribeToStream();
      _markRead();
    } else {
      _messages.addAll([
        _ChatMessage('Hello ${widget.title.split(' ').first}, I would like to confirm the service details.', false, '10:18 AM'),
        _ChatMessage('Thank you for reaching out! How can I help?', true, '10:30 AM'),
      ]);
    }
  }

  Future<void> _loadHistory() async {
    try {
      final history = await context.read<MessagingService>().getMessages(conversationId: widget.conversationId!);
      if (!mounted) return;
      setState(() => _liveMessages = history);
    } catch (e) {
      // History load failure is non-fatal; the realtime stream may still work
    }
  }

  void _subscribeToStream() {
    _subscription = context
        .read<MessagingService>()
        .messagesStream(conversationId: widget.conversationId!)
        .listen((rows) {
      if (!mounted) return;
      setState(() {
        _liveMessages =
            rows.map((row) => ChatMessage.fromMap(Map<String, dynamic>.from(row))).toList()
              ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      });
      _markRead();
    });
  }

  Future<void> _markRead() async {
    try {
      await context.read<MessagingService>().markConversationRead(
            conversationId: widget.conversationId!,
            userId: widget.currentUserId!,
          );
    } catch (e) {
      // Non-fatal
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    if (widget._isLive) {
      _controller.clear();
      try {
        await context.read<MessagingService>().sendMessage(
              conversationId: widget.conversationId!,
              senderId: widget.currentUserId!,
              text: text,
            );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Message failed to send: $e')),
        );
      }
    } else {
      setState(() {
        _messages.add(_ChatMessage(text, false, 'Now'));
        _controller.clear();
      });
    }
  }

  bool _isUploadingImage = false;

  @override
  void dispose() {
    _subscription?.cancel();
    _controller.dispose();
    super.dispose();
  }

  static String _timeLabel(DateTime time) {
    final local = time.toLocal();
    return DateFormat('h:mm a').format(local);
  }

  void _showAttachmentSheet() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Wrap(
            children: [
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryFixed.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
                ),
                title: const Text('Take Photo with Camera', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Capture electrical work or site issue'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndSendImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryFixed.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
                ),
                title: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Select photo from your device'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndSendImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndSendImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1600,
      );
      if (picked == null) return;

      setState(() => _isUploadingImage = true);

      final bytes = await picked.readAsBytes();
      final ext = picked.name.split('.').last.toLowerCase();
      final caption = _controller.text.trim();

      if (widget._isLive) {
        if (!mounted) return;
        final messagingService = context.read<MessagingService>();
        final imageUrl = await messagingService.uploadChatAttachment(
              conversationId: widget.conversationId!,
              bytes: bytes,
              fileExtension: ext,
            );
        _controller.clear();
        await messagingService.sendMessage(
              conversationId: widget.conversationId!,
              senderId: widget.currentUserId!,
              text: caption.isNotEmpty ? caption : null,
              imageUrl: imageUrl,
            );
      } else {
        setState(() {
          _messages.add(_ChatMessage(
            caption.isNotEmpty ? caption : '📷 Photo',
            false,
            'Now',
            imageUrl: picked.path,
          ));
          _controller.clear();
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send image: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isUploadingImage = false);
      }
    }
  }

  void _openFullScreenImage(String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            elevation: 0,
            title: const Text('Photo Preview', style: TextStyle(fontSize: 16)),
          ),
          body: Center(
            child: InteractiveViewer(
              panEnabled: true,
              boundaryMargin: const EdgeInsets.all(20),
              minScale: 0.5,
              maxScale: 4.0,
              child: imageUrl.startsWith('http')
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.contain,
                      placeholder: (_, __) => const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                      errorWidget: (_, __, ___) => const Icon(
                        Icons.broken_image_rounded,
                        color: Colors.white70,
                        size: 64,
                      ),
                    )
                  : Image.file(
                      File(imageUrl),
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_rounded,
                        color: Colors.white70,
                        size: 64,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myUserId = widget.currentUserId ?? '';

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final lastIncoming = widget._isLive
            ? (_liveMessages.isNotEmpty ? _liveMessages.last.text : null)
            : (_messages.isNotEmpty ? _messages.last.message : null);
        Navigator.of(context).pop(lastIncoming);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          titleSpacing: 0,
          title: Row(children: [
            CircleAvatar(
              radius: 18,
              backgroundImage: widget.avatarUrl != null
                  ? NetworkImage(widget.avatarUrl!)
                  : AssetImage(widget.avatarAsset ?? 'assets/images/avatar_john.png') as ImageProvider,
            ),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Text(widget._isLive ? 'Online' : 'Available to help', style: const TextStyle(fontSize: 11, color: Colors.white70)),
            ]),
          ]),
          actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.more_vert_rounded))],
        ),
        body: Column(children: [
          Expanded(
            child: widget._isLive && _liveMessages.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    reverse: widget._isLive,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: widget._isLive ? _liveMessages.length : _messages.length,
                    itemBuilder: (_, index) {
                      final bool isIncoming;
                      final String messageText;
                      final String? imageUrl;
                      final String timeLabel;
                      if (widget._isLive) {
                        // Reversed list: iterate newest-first visually
                        final message = _liveMessages[_liveMessages.length - 1 - index];
                        isIncoming = message.senderId != myUserId;
                        messageText = message.text;
                        imageUrl = message.imageUrl;
                        timeLabel = _timeLabel(message.createdAt);
                      } else {
                        final item = _messages[index];
                        isIncoming = item.isIncoming;
                        messageText = item.message;
                        imageUrl = item.imageUrl;
                        timeLabel = item.time;
                      }

                      return Align(
                        alignment: isIncoming ? Alignment.centerLeft : Alignment.centerRight,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          constraints: const BoxConstraints(maxWidth: 290),
                          decoration: BoxDecoration(
                            color: isIncoming ? Colors.white : AppColors.primary,
                            borderRadius: BorderRadius.circular(16).copyWith(
                              bottomLeft: isIncoming ? const Radius.circular(4) : null,
                              bottomRight: isIncoming ? null : const Radius.circular(4),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              // Image attachment thumbnail
                              if (imageUrl != null && imageUrl.isNotEmpty) ...[
                                GestureDetector(
                                  onTap: () => _openFullScreenImage(imageUrl!),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      constraints: const BoxConstraints(maxHeight: 220, minWidth: 200),
                                      color: Colors.black12,
                                      child: imageUrl.startsWith('http')
                                          ? CachedNetworkImage(
                                              imageUrl: imageUrl,
                                              fit: BoxFit.cover,
                                              placeholder: (_, __) => const SizedBox(
                                                height: 160,
                                                child: Center(
                                                  child: CircularProgressIndicator(strokeWidth: 2),
                                                ),
                                              ),
                                              errorWidget: (_, __, ___) => const SizedBox(
                                                height: 120,
                                                child: Center(
                                                  child: Icon(Icons.broken_image_rounded, color: Colors.grey),
                                                ),
                                              ),
                                            )
                                          : Image.file(
                                              File(imageUrl),
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => const SizedBox(
                                                height: 120,
                                                child: Center(
                                                  child: Icon(Icons.broken_image_rounded, color: Colors.grey),
                                                ),
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                                if (messageText.isNotEmpty && messageText != '📷 Photo')
                                  const SizedBox(height: 6),
                              ],

                              // Text message / caption
                              if (messageText.isNotEmpty && (imageUrl == null || messageText != '📷 Photo'))
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    messageText,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: isIncoming ? AppColors.onSurface : Colors.white,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 3),
                              Text(
                                timeLabel,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isIncoming ? AppColors.onSurfaceVariant : Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Uploading progress banner
          if (_isUploadingImage)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppColors.primaryFixed.withValues(alpha: 0.4),
              child: const Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Uploading photo to chat...',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                  ),
                ],
              ),
            ),

          // Input field bar
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              color: Colors.white,
              child: Row(children: [
                IconButton(
                  onPressed: _isUploadingImage ? null : _showAttachmentSheet,
                  tooltip: 'Send photo',
                  icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primary),
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: 'Write a message...',
                      filled: true,
                      fillColor: AppColors.surfaceContainerLow,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _isUploadingImage ? null : _send,
                  tooltip: 'Send message',
                  icon: const Icon(Icons.send_rounded, color: AppColors.primary),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

// ============================================================================
// NOTIFICATIONS
// Live from the notifications table when configured; seeded demo items in
// mock mode.
// ============================================================================

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool get _useBackend => SupabaseConfig.isConfigured;

  bool _isLoading = false;
  List<AppNotification> _notifications = [];
  final List<_NotificationItem> _items = [
    _NotificationItem(Icons.assignment_turned_in_outlined, 'Service request accepted', 'John Kato accepted your electrical installation request.', '10 min ago', AppColors.primary, false),
    _NotificationItem(Icons.payments_outlined, 'Payment received', 'Your payment of UGX 50,000 was successful.', 'Yesterday', const Color(0xFF2E7D32), false),
    _NotificationItem(Icons.verified_outlined, 'Profile verified', 'Your account details have been successfully verified.', '2 days ago', const Color(0xFF785900), true),
  ];

  IconData _iconFor(String type) {
    switch (type) {
      case 'verification_approved':
        return Icons.verified_outlined;
      case 'verification_rejected':
        return Icons.gavel_outlined;
      case 'payment_successful':
        return Icons.payments_outlined;
      case 'payment_failed':
        return Icons.money_off_outlined;
      case 'withdrawal_successful':
        return Icons.account_balance_wallet_outlined;
      case 'service_request_received':
        return Icons.assignment_outlined;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  Color _colorFor(String type) {
    if (type.contains('failed') || type.contains('rejected')) return AppColors.error;
    if (type.contains('payment') || type.contains('withdrawal')) return const Color(0xFF2E7D32);
    return AppColors.primary;
  }

  @override
  void initState() {
    super.initState();
    if (_useBackend) _load();
  }

  Future<void> _load() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;
    setState(() => _isLoading = true);
    try {
      final notifications = await context.read<NotificationService>().getNotifications(userId: userId);
      if (!mounted) return;
      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load notifications: $e')),
      );
    }
  }

  Future<void> _markAllRead() async {
    if (_useBackend) {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId != null) {
        try {
          await context.read<NotificationService>().markAllRead(userId: userId);
        } catch (e) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
        }
      }
    }
    if (!mounted) return;
    setState(() {
      for (final item in _items) {
        item.isRead = true;
      }
    });
    _load();
  }

  Future<void> _markRead(AppNotification notification) async {
    if (notification.isRead) return;
    try {
      await context.read<NotificationService>().markRead(notificationId: notification.id);
      if (!mounted) return;
      _load();
    } catch (e) {
      // Non-fatal
    }
  }

  @override
  Widget build(BuildContext context) {
    final showLive = _useBackend && _notifications.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [TextButton(onPressed: _markAllRead, child: const Text('Mark all read', style: TextStyle(color: Colors.white)))],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                if (_useBackend) await _load();
              },
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.containerPadding),
                children: [
                  Text('Recent activity', style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: AppSpacing.sm),
                  if (_useBackend && _notifications.isEmpty && !_isLoading)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Center(
                        child: Text(
                          'You are all caught up.',
                          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.onSurfaceVariant),
                        ),
                      ),
                    )
                  else if (showLive)
                    ..._notifications.map((notification) => Card(
                          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                          elevation: 0,
                          color: notification.isRead ? Colors.white : AppColors.primaryFixed.withValues(alpha: .34),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
                          child: ListTile(
                            onTap: () => _markRead(notification),
                            contentPadding: const EdgeInsets.all(14),
                            leading: CircleAvatar(
                              backgroundColor: _colorFor(notification.notificationType).withValues(alpha: .12),
                              child: Icon(_iconFor(notification.notificationType), color: _colorFor(notification.notificationType)),
                            ),
                            title: Text(notification.title, style: AppTextStyles.bodyMedium.copyWith(fontWeight: notification.isRead ? FontWeight.w600 : FontWeight.w800)),
                            subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: Text(notification.message, style: AppTextStyles.bodyMedium)),
                            trailing: Text(DateFormat('MMM d').format(notification.createdAt.toLocal()), style: const TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant)),
                          ),
                        ))
                  else
                    ..._items.map((item) => Card(
                          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                          elevation: 0,
                          color: item.isRead ? Colors.white : AppColors.primaryFixed.withValues(alpha: .34),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
                          child: ListTile(
                            onTap: () => setState(() => item.isRead = true),
                            contentPadding: const EdgeInsets.all(14),
                            leading: CircleAvatar(backgroundColor: item.color.withValues(alpha: .12), child: Icon(item.icon, color: item.color)),
                            title: Text(item.title, style: AppTextStyles.bodyMedium.copyWith(fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w800)),
                            subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: Text(item.detail, style: AppTextStyles.bodyMedium)),
                            trailing: Text(item.time, style: const TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant)),
                          ),
                        )),
                ],
              ),
            ),
    );
  }
}

// ============================================================================
// SUPPORT (local form until admin tooling exists)
// ============================================================================

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  void _showSupportForm(BuildContext context) {
    final controller = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(sheetContext).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Contact support', style: AppTextStyles.titleLarge),
          const SizedBox(height: 8),
          const Text('Tell us what you need and our team will get back to you.'),
          const SizedBox(height: 16),
          TextField(controller: controller, minLines: 4, maxLines: 6, decoration: const InputDecoration(labelText: 'How can we help?', border: OutlineInputBorder())),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () { Navigator.pop(sheetContext); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your support request has been sent.'))); }, child: const Text('Send request'))),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topics = [
      (Icons.calendar_month_outlined, 'Bookings & requests', 'Manage, reschedule, or track your service.'),
      (Icons.account_balance_wallet_outlined, 'Payments & wallet', 'Get help with payments and receipts.'),
      (Icons.verified_user_outlined, 'Verification & account', 'Profile, safety, and verification help.'),
    ];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Help & Support'), backgroundColor: AppColors.primary, foregroundColor: Colors.white),
      body: ListView(padding: const EdgeInsets.all(AppSpacing.containerPadding), children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(AppRadius.lg)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.support_agent_rounded, color: Colors.white, size: 34),
            const SizedBox(height: 12),
            Text('How can we help?', style: AppTextStyles.titleLarge.copyWith(color: Colors.white)),
            const SizedBox(height: 4),
            Text('Browse common topics or contact the MUKS Connect team.', style: AppTextStyles.bodyMedium.copyWith(color: Colors.white70)),
          ]),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Help topics', style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: AppSpacing.sm),
        ...topics.map((topic) => Card(
              elevation: 0,
              color: Colors.white,
              child: ListTile(leading: Icon(topic.$1, color: AppColors.primary), title: Text(topic.$2, style: const TextStyle(fontWeight: FontWeight.w600)), subtitle: Text(topic.$3), trailing: const Icon(Icons.chevron_right_rounded)),
            )),
        const SizedBox(height: AppSpacing.lg),
        OutlinedButton.icon(onPressed: () => _showSupportForm(context), icon: const Icon(Icons.mail_outline_rounded), label: const Text('Send a support request'), style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16))),
      ]),
    );
  }
}

class _Conversation {
  const _Conversation(this.name, this.preview, this.time, this.unread, this.avatar);
  final String name, preview, time, avatar;
  final int unread;
  _Conversation copyWith({String? preview, String? time, int? unread}) => _Conversation(name, preview ?? this.preview, time ?? this.time, unread ?? this.unread, avatar);
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.name,
    required this.preview,
    required this.time,
    required this.unread,
    required this.avatarAsset,
    required this.onTap,
    this.avatarUrl,
  });

  final String name, preview, time, avatarAsset;
  final String? avatarUrl;
  final int unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        color: Colors.white,
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md), side: BorderSide(color: AppColors.outlineVariant.withValues(alpha: .3))),
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.all(AppSpacing.md),
          leading: CircleAvatar(
            radius: 24,
            backgroundImage: avatarUrl != null
                ? NetworkImage(avatarUrl!)
                : AssetImage(avatarAsset) as ImageProvider,
          ),
          title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(time, style: const TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant)),
            const SizedBox(height: 6),
            if (unread > 0) CircleAvatar(radius: 10, backgroundColor: AppColors.primary, child: Text('$unread', style: const TextStyle(fontSize: 10, color: Colors.white))),
          ]),
        ),
      );
}

class _ChatMessage {
  const _ChatMessage(this.message, this.isIncoming, this.time, {this.imageUrl});
  final String message, time;
  final bool isIncoming;
  final String? imageUrl;
}

class _NotificationItem {
  _NotificationItem(this.icon, this.title, this.detail, this.time, this.color, this.isRead);
  final IconData icon;
  final String title, detail, time;
  final Color color;
  bool isRead;
}
