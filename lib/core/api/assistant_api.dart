import '../models/assistant_message.dart';
import 'api_client.dart';

class AssistantApi {
  AssistantApi(this._client);
  final ApiClient _client;

  /// [history] should be the last ~10 prior turns (oldest first), as
  /// {role: 'user'|'assistant', text: ...} maps — the backend is stateless
  /// across requests, so conversation memory only exists if replayed back
  /// on every call.
  Future<AssistantChatResponse> chat(String message, {List<Map<String, String>> history = const []}) =>
      _client.post<Map<String, dynamic>>(
        '/assistant/chat',
        body: {'message': message, 'history': history},
        map: (d) => d as Map<String, dynamic>,
      ).then((d) => AssistantChatResponse.fromJson(d));
}
