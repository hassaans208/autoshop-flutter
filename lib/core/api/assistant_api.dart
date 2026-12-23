import '../models/assistant_message.dart';
import 'api_client.dart';

class AssistantApi {
  AssistantApi(this._client);
  final ApiClient _client;

  Future<AssistantChatResponse> chat(String message) => _client.post<Map<String, dynamic>>(
        '/assistant/chat',
        body: {'message': message},
        map: (d) => d as Map<String, dynamic>,
      ).then((d) => AssistantChatResponse.fromJson(d));
}
