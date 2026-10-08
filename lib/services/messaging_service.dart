import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';

// ============================================================================
// MESSAGING SERVICE - Conversations & chat over Supabase (Realtime)
//
// Backed by the conversations / messages tables in 001_core_schema.sql.
// Realtime streaming requires `messages` to be added to the supabase_realtime
// publication (Database > Replication in the Supabase dashboard).
// ============================================================================

class ConversationSummary {
  final String conversationId;
  final String counterpartUserId;
  final String counterpartName;
  final String? counterpartImageUrl;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final int unreadCount;

  const ConversationSummary({
    required this.conversationId,
    required this.counterpartUserId,
    required this.counterpartName,
    this.counterpartImageUrl,
    this.lastMessage,
    this.lastMessageAt,
    this.unreadCount = 0,
  });
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String text;
  final String? imageUrl;
  final bool isRead;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    this.imageUrl,
    required this.isRead,
    required this.createdAt,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id'] as String,
      conversationId: map['conversation_id'] as String,
      senderId: map['sender_id'] as String,
      text: (map['message_text'] as String?) ?? '',
      imageUrl: map['image_url'] as String?,
      isRead: (map['is_read'] ?? false) as bool,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

class MessagingService {
  final SupabaseClient supabase;

  MessagingService({required this.supabase});

  /// All conversations for a user (as customer or professional), with
  /// counterpart user info and unread message counts.
  Future<List<ConversationSummary>> getConversations({required String userId}) async {
    // Conversations where the user is either party. The RLS policies scope
    // reads to participants anyway; the or() keeps the client-side shape
    // correct for professionals whose profile id differs from their user id.
    final professionalId = await _currentProfessionalId();

    var query = supabase.from('conversations').select('''
          *,
          customer_user:users(full_name, profile_image_url),
          professional_profile:professional_profiles(
            user_id,
            users(full_name, profile_image_url)
          )
        ''');

    query = professionalId != null
        ? query.or('customer_id.eq.$userId,professional_id.eq.$professionalId')
        : query.eq('customer_id', userId);

    final rows = await query.order('last_message_at', ascending: false);

    final summaries = <ConversationSummary>[];
    for (final row in List<Map<String, dynamic>>.from(rows)) {
      final isCustomer = row['customer_id'] == userId;
      final customerUser = row['customer_user'] as Map<String, dynamic>?;
      final profProfile = row['professional_profile'] as Map<String, dynamic>?;
      final profUser = profProfile?['users'] as Map<String, dynamic>?;

      final counterpartName = isCustomer
          ? (customerUser?['full_name'] as String? ?? 'Professional')
          : (profUser?['full_name'] as String? ?? 'Customer');
      final counterpartImage = isCustomer
          ? (customerUser?['profile_image_url'] as String?)
          : (profUser?['profile_image_url'] as String?);
      final counterpartUserId = isCustomer
          ? (profProfile?['user_id'] as String?)
          : (row['customer_id'] as String?);

      final conversationIdValue = row['id'] as String;

      // Latest inbound message preview + unread count for this conversation.
      // Inbox sizes are small, so the extra round-trip per conversation is fine.
      final recent = await supabase
          .from('messages')
          .select('message_text, sender_id, is_read, created_at')
          .eq('conversation_id', conversationIdValue)
          .order('created_at', ascending: false)
          .limit(1);

      String? lastMessage;
      DateTime? lastMessageAt;
      var unreadCount = 0;
      if (recent.isNotEmpty) {
        final latest = recent.first;
        lastMessage = latest['message_text'] as String?;
        lastMessageAt =
            latest['created_at'] != null ? DateTime.parse(latest['created_at'] as String) : null;
        if (latest['sender_id'] != userId && (latest['is_read'] ?? false) == false) {
          unreadCount = await supabase
              .from('messages')
              .select('id')
              .eq('conversation_id', conversationIdValue)
              .eq('is_read', false)
              .neq('sender_id', userId)
              .count()
              .then((c) => c.count);
        }
      }

      summaries.add(ConversationSummary(
        conversationId: conversationIdValue,
        counterpartUserId: counterpartUserId ?? '',
        counterpartName: counterpartName,
        counterpartImageUrl: counterpartImage,
        lastMessage: lastMessage,
        lastMessageAt: lastMessageAt,
        unreadCount: unreadCount,
      ));
    }
    return summaries;
  }

  /// Find or create the 1:1 conversation between a customer and a
  /// professional. Handles the race where both parties open the chat at once
  /// by re-selecting on a unique violation of UNIQUE(customer_id, professional_id).
  Future<String> getOrCreateConversation({
    required String customerId,
    required String professionalProfileId,
    String? jobId,
  }) async {
    final existing = await supabase
        .from('conversations')
        .select('id')
        .eq('customer_id', customerId)
        .eq('professional_id', professionalProfileId)
        .maybeSingle();

    if (existing != null) return existing['id'] as String;

    try {
      final created = await supabase
          .from('conversations')
          .insert({
            'customer_id': customerId,
            'professional_id': professionalProfileId,
            if (jobId != null) 'job_id': jobId,
          })
          .select('id')
          .single();
      return created['id'] as String;
    } catch (e) {
      // Lost an insert race — the other party created it first.
      final existingAfterRace = await supabase
          .from('conversations')
          .select('id')
          .eq('customer_id', customerId)
          .eq('professional_id', professionalProfileId)
          .maybeSingle();
      if (existingAfterRace != null) return existingAfterRace['id'] as String;
      rethrow;
    }
  }

  /// Message history for a conversation, oldest first
  Future<List<ChatMessage>> getMessages({required String conversationId}) async {
    final rows = await supabase
        .from('messages')
        .select()
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);

    return List<Map<String, dynamic>>.from(rows).map(ChatMessage.fromMap).toList();
  }

  /// Live stream of messages for a conversation, newest first from the wire
  /// (callers typically reverse for display).
  Stream<List<Map<String, dynamic>>> messagesStream({required String conversationId}) {
    return supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at');
  }

  /// Upload a chat image attachment to Supabase Storage and return its public URL.
  Future<String> uploadChatAttachment({
    required String conversationId,
    required Uint8List bytes,
    required String fileExtension,
  }) async {
    final fileName = '${conversationId}_${DateTime.now().millisecondsSinceEpoch}.$fileExtension';
    final path = '$conversationId/$fileName';

    await supabase.storage.from('chat-attachments').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: fileExtension.toLowerCase() == 'png' ? 'image/png' : 'image/jpeg',
            upsert: true,
          ),
        );

    final publicUrl = supabase.storage.from('chat-attachments').getPublicUrl(path);
    return publicUrl;
  }

  /// Send a message (text, photo, or both) and bump the conversation's
  /// last_message_at so the inbox ordering stays fresh.
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String senderId,
    String? text,
    String? imageUrl,
  }) async {
    final trimmed = text?.trim() ?? '';
    if (trimmed.isEmpty && (imageUrl == null || imageUrl.isEmpty)) {
      throw ArgumentError('Message text or image attachment must be provided');
    }

    final inserted = await supabase
        .from('messages')
        .insert({
          'conversation_id': conversationId,
          'sender_id': senderId,
          'message_text': trimmed.isNotEmpty ? trimmed : (imageUrl != null ? '📷 Photo' : ''),
          if (imageUrl != null) 'image_url': imageUrl,
        })
        .select()
        .single();

    await supabase
        .from('conversations')
        .update({'last_message_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', conversationId);

    return ChatMessage.fromMap(inserted);
  }

  /// Mark all messages the user has received in a conversation as read
  Future<void> markConversationRead({
    required String conversationId,
    required String userId,
  }) async {
    await supabase
        .from('messages')
        .update({'is_read': true, 'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('conversation_id', conversationId)
        .eq('is_read', false)
        .neq('sender_id', userId);
  }

  Future<String?> _currentProfessionalId() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return null;
    try {
      final row = await supabase
          .from('professional_profiles')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();
      return row?['id'] as String?;
    } catch (e) {
      return null;
    }
  }
}
