import '../enum/chat_entry_kind.dart';
import 'chat_entry.dart';

class MessageThread {
  const MessageThread({
    required this.id,
    required this.name,
    required this.avatar,
    required this.entries,
    this.unread = 0,
    this.time = '12:12',
    this.chatAvatar,
    this.historyLabel,
    this.initialPreview,
    this.peerId,
    this.remark = '',
  });

  final String id;
  final String? peerId;
  final String name;
  final String remark;
  String get displayName => remark.isEmpty ? name : remark;
  final String avatar;
  final List<ChatEntry> entries;
  final int unread;
  final String time;
  final String? chatAvatar;
  final String? historyLabel;
  final String? initialPreview;

  static const waitingForReplyMessage = '需要对方回复后才能发送下一条消息';

  bool get isWaitingForReply =>
      entries.any((entry) => entry.isMine && entry.countsAsMessage) &&
      !hasPeerReply;

  /// 话单不属于双方发送的消息，早于本人消息的来信也不算回复。
  bool get hasPeerReply {
    var hasOutgoingMessage = false;
    for (final entry in entries) {
      if (!entry.countsAsMessage) continue;
      if (entry.isMine) {
        hasOutgoingMessage = true;
      } else if (hasOutgoingMessage) {
        return true;
      }
    }
    return false;
  }

  /// 每条主动发送的消息或礼物只计一次；系统话单不参与热聊。
  int get heat => entries
      .where(
        (entry) =>
            entry.isMine &&
            entry.kind != ChatEntryKind.voiceCall &&
            entry.kind != ChatEntryKind.videoCall,
      )
      .length;

  String get preview {
    if (initialPreview case final preview?) return preview;
    if (entries.isEmpty) return '打个招呼，开启聊天吧';
    final last = entries.last;
    return switch (last.kind) {
      ChatEntryKind.gift => '[礼物] ${last.content}',
      ChatEntryKind.text => last.content,
      ChatEntryKind.photo => '[图片]',
      ChatEntryKind.voice => '[语音]',
      ChatEntryKind.voiceCall => '[语音通话]',
      ChatEntryKind.videoCall => '[视频通话]',
      ChatEntryKind.invitation => '[活动邀约]',
    };
  }

  MessageThread copyWith({
    String? peerId,
    String? remark,
    List<ChatEntry>? entries,
    int? unread,
    String? time,
  }) => MessageThread(
    id: id,
    peerId: peerId ?? this.peerId,
    name: name,
    remark: remark ?? this.remark,
    avatar: avatar,
    entries: entries ?? this.entries,
    unread: unread ?? this.unread,
    time: time ?? this.time,
    chatAvatar: chatAvatar,
    historyLabel: historyLabel,
    initialPreview: entries == null ? initialPreview : null,
  );
  factory MessageThread.fromJson(Map<String, dynamic> json) => MessageThread(
    id: json['id'] as String,
    peerId: json['peerId'] as String?,
    name: json['name'] as String,
    remark: json['remark'] as String? ?? '',
    avatar: json['avatar'] as String,
    entries: List.unmodifiable(
      (json['entries'] as List? ?? const []).map(
        (item) => ChatEntry.fromJson(item as Map<String, dynamic>),
      ),
    ),
    unread: json['unread'] as int? ?? 0,
    time: json['time'] as String? ?? '12:12',
    chatAvatar: json['chatAvatar'] as String?,
    historyLabel: json['historyLabel'] as String?,
    initialPreview: json['initialPreview'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'peerId': peerId,
    'name': name,
    'remark': remark,
    'avatar': avatar,
    'entries': entries.map((item) => item.toJson()).toList(),
    'unread': unread,
    'time': time,
    'chatAvatar': chatAvatar,
    'historyLabel': historyLabel,
    'initialPreview': initialPreview,
  };
}
