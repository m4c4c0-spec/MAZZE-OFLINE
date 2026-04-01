import 'package:get_it/get_it.dart';
import '../../domain/repositories/map_repository.dart';
import '../../data/repositories/map_repository_impl.dart';
import '../../domain/repositories/poi_repository.dart';
import '../../data/repositories/poi_repository_impl.dart';
import '../../data/datasources/sqlite_poi_datasource.dart';
import '../../domain/repositories/routing_repository.dart';
import '../../data/repositories/graphhopper_repository_impl.dart';

final sl = GetIt.instance; // Service Locator

Future<void> initDependencies() async {
  // Datasources
  sl.registerLazySingleton(() => SqlitePoiDatasource());
  
  // Repositories
  sl.registerLazySingleton<IMapRepository>(() => MapRepositoryImpl());
  sl.registerLazySingleton<IPoiRepository>(() => PoiRepositoryImpl(sl()));
  sl.registerLazySingleton<IRoutingRepository>(() => GraphHopperRepositoryImpl());
}
