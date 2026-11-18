import 'package:injectable/injectable.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/home/data/datasources/home_remote_data_source.dart';
import 'package:thoothu/features/home/domain/entities/home_summary.dart';
import 'package:thoothu/features/home/domain/repositories/home_repository.dart';

@LazySingleton(as: HomeRepository)
class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl(this._remoteDataSource);

  final HomeRemoteDataSource _remoteDataSource;

  @override
  Future<Result<HomeSummary>> getSummary() =>
      Result.guard(_remoteDataSource.getSummary);
}
