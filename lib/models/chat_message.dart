enum ChatMessageRole {
  user('user'),
  assistant('assistant');

  const ChatMessageRole(this.apiName);

  final String apiName;
}

class ChatMessage {
  ChatMessage({
    required this.role,
    required this.content,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  ChatMessage.user(String content)
    : this(role: ChatMessageRole.user, content: content);

  ChatMessage.assistant(String content)
    : this(role: ChatMessageRole.assistant, content: content);

  final ChatMessageRole role;
  final String content;
  final DateTime createdAt;

  bool get isUser => role == ChatMessageRole.user;

  Map<String, String> toGroqMessage() {
    return {'role': role.apiName, 'content': content};
  }
}
