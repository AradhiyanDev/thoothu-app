import 'package:injectable/injectable.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/home/domain/entities/home_summary.dart';
import 'package:thoothu/features/home/domain/repositories/home_repository.dart';

@injectable
class GetHomeSummary {
  const GetHomeSummary(this._repository);

  final HomeRepository _repository;

  Future<Result<HomeSummary>> call() => _repository.getSummary();
}
