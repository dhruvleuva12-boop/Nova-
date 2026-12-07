import '../core/network/api_client.dart';
import '../core/errors/app_exception.dart';

class ToolInfo {
  ToolInfo({required this.name, required this.description, required this.runsOn, required this.requiresConfirmation});
  final String name;
  final String description;
  final String runsOn;
  final bool requiresConfirmation;
}

/// GET /api/v1/tools and POST /api/v1/tools/:name/run
class ToolsService {
  ToolsService(this._api);
  final ApiClient _api;

  Future<List<ToolInfo>> list() async {
    final r = await _api.get('/api/v1/tools');
    return [
      for (final t in (r['tools'] as List? ?? const []))
        ToolInfo(
          name: t['name'] as String,
          description: t['description'] as String,
          runsOn: t['runsOn'] as String,
          requiresConfirmation: t['requiresConfirmation'] as bool,
        ),
    ];
  }

  Future<num> calculate(String expression) async {
    try {
      final r = await _api.post('/api/v1/tools/calculate/run', {'input': {'expression': expression}});
      return (r['data'] as Map)['result'] as num;
    } on AppException catch (e) {
      throw AppException(e.message);
    }
  }

  /// Backend returns {ok:false,error} with HTTP 400 for bad expressions; the
  /// ApiClient surfaces `error` as the exception message.
}
