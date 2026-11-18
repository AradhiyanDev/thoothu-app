import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thoothu/features/home/data/models/home_summary_model.dart';
import 'package:thoothu/features/home/domain/entities/home_summary.dart';

@injectable
class HomeRemoteDataSource {
  HomeRemoteDataSource(this._supabase);

  final SupabaseClient _supabase;

  Future<HomeSummary> getSummary() async {
    final response = await _supabase.rpc('get_home_summary');
    final json = switch (response) {
      Map<String, dynamic>() => response,
      String() => jsonDecode(response) as Map<String, dynamic>,
      _ => <String, dynamic>{},
    };
    return HomeSummaryModel.fromJson(json).toEntity();
  }
}
