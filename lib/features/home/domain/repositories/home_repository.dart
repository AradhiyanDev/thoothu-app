import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/home/domain/entities/home_summary.dart';

abstract interface class HomeRepository {
  Future<Result<HomeSummary>> getSummary();
}
