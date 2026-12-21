import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import '../../../core/network/api_client.dart';
import '../../planner/repositories/weekly_plan_repository.dart';
import 'discovery_repository.dart';

class StarterEntryPreparation {
  final Map<String, dynamic>? data;
  final DiscoveryPreparation? discovery;
  const StarterEntryPreparation(this.data, {this.discovery});

  static bool shouldOffer(Map<String, dynamic>? data) {
    final run = data?['run'];
    return data?['eligible'] == true ||
        (data?['hasAccess'] == true &&
            run is Map &&
            (run['plan'] is! Map || (run['plan'] as Map)['status'] == 'DRAFT'));
  }
}

class StarterPlanRepository extends WeeklyPlanRepository {
  /// Previewing writes no account data, so an interrupted request can be retried.
  static Future<Map<String, dynamic>> previewGuest({
    required Map<String, dynamic> profile,
    required String timezone,
    Dio? client,
  }) async {
    final api = client ?? ApiClient.shared.client;
    for (var attempt = 0;; attempt++) {
      try {
        final response = await api.post<dynamic>('/api/plans/starter/preview',
            data: {'profile': profile, 'timezone': timezone},
            options: Options(
                responseType: ResponseType.plain,
                receiveTimeout: const Duration(seconds: 60)));
        // Decode only successful responses: a proxy's HTML error must retain
        // its HTTP status so the retry policy can recognize it.
        final body = response.data is String
            ? jsonDecode(response.data as String)
            : response.data;
        final data = body is Map ? body['data'] : null;
        if (data is! Map ||
            data['token'] is! String ||
            data['preview'] is! Map) {
          throw const FormatException('Invalid starter preview response');
        }
        return Map<String, dynamic>.from(data);
      } on DioException catch (error) {
        final response = error.response;
        if (response?.data is String) {
          try {
            response!.data = jsonDecode(response.data as String);
          } on FormatException {
            // Proxy HTML has no API error payload; preserve its status.
          }
        }
        final status = error.response?.statusCode;
        final transient = error.type == DioExceptionType.connectionError ||
            error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.receiveTimeout ||
            error.type == DioExceptionType.sendTimeout ||
            status == 502 ||
            status == 504;
        if (attempt > 0 || !transient) rethrow;
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    }
  }

  Future<void> prepareUnlock(String id) async {
    await ApiClient.shared.post<Map<String, dynamic>>(
        '/api/plans/starter/validate',
        data: {'planId': id});
  }

  Future<Map<String, dynamic>> current() async {
    final response =
        await ApiClient.shared.get<Map<String, dynamic>>('/api/plans/starter');
    return Map<String, dynamic>.from(response.data!['data'] as Map);
  }

  Future<Map<String, dynamic>> start() async {
    final zone = await FlutterTimezone.getLocalTimezone();
    final response = await ApiClient.shared.post<Map<String, dynamic>>(
        '/api/plans/starter',
        data: {'timezone': zone.identifier});
    return Map<String, dynamic>.from(response.data!['data'] as Map);
  }
}
