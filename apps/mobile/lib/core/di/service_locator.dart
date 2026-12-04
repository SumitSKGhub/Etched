import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../features/wallet/data/datasources/reown_wallet_data_source.dart';
import '../../features/wallet/data/datasources/wallet_data_source.dart';
import '../../features/wallet/data/repositories/wallet_repository_impl.dart';
import '../../features/wallet/domain/repositories/wallet_repository.dart';
import '../../features/wallet/domain/usecases/connect_wallet.dart';
import '../../features/wallet/domain/usecases/disconnect_wallet.dart';
import '../../features/wallet/domain/usecases/restore_wallet_session.dart';
import '../../features/wallet/domain/usecases/watch_wallet_session.dart';
import '../../features/wallet/presentation/bloc/wallet_bloc.dart';
import '../config/app_config.dart';

/// The app's dependency registry, wired by hand (no code generation).
/// This is the one place that knows which implementation backs each
/// interface. Tests register fakes instead.
final GetIt sl = GetIt.instance;

void setupLocator(
  AppConfig config, {
  required BuildContext Function() contextProvider,
}) {
  sl.registerSingleton<AppConfig>(config);

  // wallet
  sl.registerLazySingleton<WalletDataSource>(
    () => ReownWalletDataSource(
      projectId: config.reownProjectId,
      chainId: config.chainId,
      contextProvider: contextProvider,
    ),
  );
  sl.registerLazySingleton<WalletRepository>(() => WalletRepositoryImpl(sl()));
  sl.registerLazySingleton<ConnectWallet>(() => ConnectWallet(sl()));
  sl.registerLazySingleton<DisconnectWallet>(() => DisconnectWallet(sl()));
  sl.registerLazySingleton<RestoreWalletSession>(
    () => RestoreWalletSession(sl()),
  );
  sl.registerLazySingleton<WatchWalletSession>(() => WatchWalletSession(sl()));
  sl.registerFactory<WalletBloc>(
    () => WalletBloc(
      connectWallet: sl(),
      disconnectWallet: sl(),
      restoreWalletSession: sl(),
      watchWalletSession: sl(),
      expectedChainId: config.chainId,
    ),
  );
}
