/// One tool Gemini executed server-side, and the outcome — mirrors the Go
/// backend's dto.AssistantToolCallResult (autoworkshop/dto/assistant_dto.go).
class AssistantToolCallResult {
  AssistantToolCallResult({
    required this.name,
    this.arguments,
    required this.statusCode,
    this.result,
    this.error,
    this.errorCode,
    this.field,
    this.rawValue,
  });

  final String name;
  final dynamic arguments;
  final int statusCode;
  final dynamic result;
  final String? error;

  // Set only when the backend flagged this as a garbled/ambiguous input
  // (e.g. a voice-to-text phone number with the wrong digit count) rather
  // than a hard failure — used to show a proper "confirm this value" input
  // instead of just more chat text.
  final String? errorCode;
  final String? field;
  final String? rawValue;

  bool get isAmbiguousInput => errorCode == 'AMBIGUOUS_INPUT';

  bool get success => statusCode >= 200 && statusCode < 300;

  factory AssistantToolCallResult.fromJson(Map<String, dynamic> j) => AssistantToolCallResult(
        name: j['name'] ?? '',
        arguments: j['arguments'],
        statusCode: j['statusCode'] is int ? j['statusCode'] as int : int.tryParse('${j['statusCode']}') ?? 0,
        result: j['result'],
        error: j['error'] as String?,
        errorCode: j['errorCode'] as String?,
        field: j['field'] as String?,
        rawValue: j['rawValue'] as String?,
      );

  /// A short, human-readable summary for the inline "✓ Created customer …"
  /// indicator shown under the assistant's reply.
  String describe() {
    if (isAmbiguousInput) {
      return 'Needs confirmation: ${field ?? 'a value'}';
    }
    if (!success) {
      return '${_actionLabel(name)} failed${error != null ? ': $error' : ''}';
    }
    final r = result;
    switch (name) {
      case 'create_customer':
        return 'Created customer ${_field(r, 'name')}';
      case 'create_car':
        return 'Added vehicle ${_field(r, 'plate')}';
      case 'create_estimate':
        return 'Created estimate ${_field(r, 'number')}';
      case 'create_invoice':
        return 'Created invoice ${_field(r, 'number')}';
      case 'add_payment':
        final payment = (r is Map) ? r['payment'] : null;
        final amount = _field(payment, 'amount');
        return 'Recorded payment${amount.isNotEmpty ? ' of $amount' : ''}';
      case 'find_customer_by_phone':
        final found = _field(r, 'name');
        return found.isNotEmpty ? 'Found customer $found' : 'Looked up customer';
      case 'list_customer_cars':
        final count = (r is List) ? r.length : 0;
        return 'Found $count vehicle(s)';
      case 'get_business_stats':
        final period = _field(r, 'period');
        return 'Pulled business stats${period.isNotEmpty ? ' for $period' : ''}';
      case 'list_unpaid_invoices':
        final count = (r is Map) ? (r['count'] ?? 0) : 0;
        return 'Found $count unpaid invoice(s)';
      default:
        return _actionLabel(name);
    }
  }

  static String _field(dynamic obj, String key) {
    if (obj is Map && obj[key] != null) return obj[key].toString();
    return '';
  }

  static String _actionLabel(String toolName) => toolName.replaceAll('_', ' ');
}

/// Mirrors dto.AssistantChatResponse — the full reply to one /assistant/chat call.
class AssistantChatResponse {
  AssistantChatResponse({required this.reply, required this.toolCalls});

  final String reply;
  final List<AssistantToolCallResult> toolCalls;

  factory AssistantChatResponse.fromJson(Map<String, dynamic> j) => AssistantChatResponse(
        reply: j['reply']?.toString() ?? '',
        toolCalls: (j['toolCalls'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(AssistantToolCallResult.fromJson)
            .toList(),
      );
}

enum ChatRole { user, assistant }

/// A single bubble in the on-screen chat transcript (not persisted — purely
/// a client-side view of the conversation for this session).
class ChatMessage {
  ChatMessage({required this.role, required this.text, this.toolCalls = const [], this.isError = false});

  final ChatRole role;
  final String text;
  final List<AssistantToolCallResult> toolCalls;
  final bool isError;
}
