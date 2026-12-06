import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:web3dart/web3dart.dart';

import '../monitoring/analytics_service.dart';
import '../monitoring/crash_reporter.dart';
import '../monitoring/feature_flags.dart';
import '../monitoring/monitoring.dart';
import '../network/certificate_pinning.dart';
import '../security/biometric_gate.dart';
import '../security/local_auth_biometric_gate.dart';
import '../security/send_guard.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/siwe_message_builder.dart';
import '../../features/auth/domain/usecases/restore_auth_session.dart';
import '../../features/auth/domain/usecases/sign_in_with_ethereum.dart';
import '../../features/auth/domain/usecases/sign_out.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/contract_board/data/datasources/board_data_source.dart';
import '../../features/contract_board/data/datasources/web3_board_data_source.dart';
import '../../features/contract_board/data/repositories/board_repository_impl.dart';
import '../../features/contract_board/domain/repositories/board_repository.dart';
import '../../features/contract_board/domain/usecases/get_latest_messages.dart';
import '../../features/contract_board/domain/usecases/post_message.dart';
import '../../features/contract_board/domain/usecases/wait_for_confirmation.dart';
import '../../features/contract_board/presentation/bloc/board_bloc.dart';
import '../../features/history/data/datasources/history_local_data_source.dart';
import '../../features/history/data/datasources/receipt_data_source.dart';
import '../../features/history/data/repositories/history_repository_impl.dart';
import '../../features/history/domain/repositories/history_repository.dart';
import '../../features/history/domain/usecases/clear_history.dart';
import '../../features/history/domain/usecases/get_history.dart';
import '../../features/history/domain/usecases/record_transaction.dart';
import '../../features/history/domain/usecases/refresh_pending_transactions.dart';
import '../../features/history/domain/usecases/update_transaction_status.dart';
import '../../features/history/presentation/bloc/history_bloc.dart';
import '../../features/token/data/datasources/token_data_source.dart';
import '../../features/token/data/datasources/web3_token_data_source.dart';
import '../../features/token/data/repositories/token_repository_impl.dart';
import '../../features/token/domain/repositories/token_repository.dart';
import '../../features/token/domain/usecases/get_token_balance.dart';
import '../../features/token/domain/usecases/prepare_transfer.dart';
import '../../features/token/domain/usecases/send_token.dart';
import '../../features/token/domain/usecases/wait_for_token_confirmation.dart';
import '../../features/token/presentation/bloc/send_token_bloc.dart';
import '../../features/token/presentation/bloc/token_balance_bloc.dart';
import '../../features/token/presentation/bloc/balance_bloc.dart';
import '../../features/wallet/data/datasources/reown_wallet_data_source.dart';
import '../../features/wallet/data/datasources/wallet_data_source.dart';
import '../../features/wallet/data/repositories/wallet_repository_impl.dart';
import '../../features/wallet/domain/repositories/wallet_repository.dart';
import '../../features/wallet/domain/usecases/connect_wallet.dart';
import '../../features/wallet/domain/usecases/disconnect_wallet.dart';
import '../../features/wallet/domain/usecases/restore_wallet_session.dart';
import '../../features/wallet/domain/usecases/watch_wallet_session.dart';
import '../../features/wallet/presentation/bloc/wallet_bloc.dart';
import '../../features/token/data/datasources/balance_data_source.dart';
import '../../features/token/data/datasources/web3_balance_data_source.dart';
import '../../features/token/data/repositories/balance_repository_impl.dart';
import '../../features/token/domain/repositories/balance_repository.dart';
import '../../features/token/domain/usecases/get_eth_balance.dart';
import '../config/app_config.dart';
import '../network/dio_rpc_service.dart';
import '../security/secure_token_store.dart';
import '../security/token_store.dart';

/// The app's dependency registry, wired by hand (no code generation).
/// This is the one place that knows which implementation backs each
/// interface. Tests register fakes instead.
final GetIt sl = GetIt.instance;

void setupLocator(
  AppConfig config, {
  required BuildContext Function() contextProvider,
  Monitoring monitoring = const Monitoring.disabled(),
}) {
  sl.registerSingleton<AppConfig>(config);
  sl.registerSingleton<CrashReporter>(monitoring.crashReporter);
  sl.registerSingleton<AnalyticsService>(monitoring.analytics);
  sl.registerSingleton<FeatureFlags>(monitoring.flags);

  // blockchain reads: one Web3Client for the whole app, over Dio
  sl.registerLazySingleton<Web3Client>(
    () => Web3Client.custom(
      DioRpcService(
        config.rpcUrl,
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 15),
          ),
        ),
      ),
    ),
  );

  // token (balance)
  sl.registerLazySingleton<BalanceDataSource>(
    () => Web3BalanceDataSource(sl()),
  );
  sl.registerLazySingleton<BalanceRepository>(
    () => BalanceRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<GetEthBalance>(() => GetEthBalance(sl()));
  sl.registerFactory<BalanceBloc>(() => BalanceBloc(getEthBalance: sl()));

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

  // security: biometric gate in front of every transaction
  sl.registerLazySingleton<BiometricGate>(LocalAuthBiometricGate.new);
  // Read on every send, so a Remote Config change applies without restart.
  sl.registerLazySingleton<SendGuard>(
    () => SendGuard(
      gate: sl(),
      isEnabled: () => sl<FeatureFlags>().biometricLockEnabled,
    ),
  );

  // auth (SIWE login against our own API)
  sl.registerLazySingleton<TokenStore>(() => const SecureTokenStore());
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => DioAuthRemoteDataSource(_createApiClient(config)),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remote: sl(),
      tokenStore: sl(),
      wallet: sl(),
      messageBuilder: SiweMessageBuilder(
        domain: config.siweDomain,
        uri: config.apiBaseUrl,
      ),
    ),
  );
  sl.registerLazySingleton<SignInWithEthereum>(() => SignInWithEthereum(sl()));
  sl.registerLazySingleton<RestoreAuthSession>(() => RestoreAuthSession(sl()));
  sl.registerLazySingleton<SignOut>(() => SignOut(sl()));
  sl.registerFactory<AuthBloc>(
    () => AuthBloc(signIn: sl(), restoreSession: sl(), signOut: sl()),
  );

  // token (ERC-20): reads via Web3Client, sends via the wallet
  sl.registerLazySingleton<TokenDataSource>(
    () => Web3TokenDataSource(client: sl(), address: AppConfig.tokenAddress),
  );
  sl.registerLazySingleton<TokenRepository>(
    () => TokenRepositoryImpl(dataSource: sl(), wallet: sl()),
  );
  sl.registerLazySingleton<GetTokenBalance>(() => GetTokenBalance(sl()));
  sl.registerLazySingleton<PrepareTransfer>(() => PrepareTransfer(sl()));
  sl.registerLazySingleton<SendToken>(() => SendToken(sl()));
  sl.registerLazySingleton<WaitForTokenConfirmation>(
    () => WaitForTokenConfirmation(sl()),
  );
  sl.registerFactory<TokenBalanceBloc>(
    () => TokenBalanceBloc(getTokenBalance: sl()),
  );
  sl.registerFactory<SendTokenBloc>(
    () => SendTokenBloc(
      prepareTransfer: sl(),
      sendToken: sl(),
      waitForConfirmation: sl(),
      recordTransaction: sl(),
      updateStatus: sl(),
      guard: sl(),
    ),
  );

  // contract board: reads via the shared Web3Client, writes via the wallet
  sl.registerLazySingleton<BoardDataSource>(
    () => Web3BoardDataSource(
      client: sl(),
      address: AppConfig.messageBoardAddress,
    ),
  );
  sl.registerLazySingleton<BoardRepository>(
    () => BoardRepositoryImpl(dataSource: sl(), wallet: sl()),
  );
  sl.registerLazySingleton<GetLatestMessages>(() => GetLatestMessages(sl()));
  sl.registerLazySingleton<PostMessage>(() => PostMessage(sl()));
  sl.registerLazySingleton<WaitForConfirmation>(
    () => WaitForConfirmation(sl()),
  );
  sl.registerFactory<BoardBloc>(
    () => BoardBloc(
      getLatestMessages: sl(),
      postMessage: sl(),
      waitForConfirmation: sl(),
      recordTransaction: sl(),
      updateStatus: sl(),
      guard: sl(),
    ),
  );

  // history: saved in Hive, pending ones re-checked through the RPC client
  sl.registerLazySingleton<HistoryLocalDataSource>(
    () => const HiveHistoryLocalDataSource(),
  );
  sl.registerLazySingleton<ReceiptDataSource>(
    () => Web3ReceiptDataSource(sl()),
  );
  sl.registerLazySingleton<HistoryRepository>(
    () => HistoryRepositoryImpl(local: sl(), receipts: sl()),
  );
  sl.registerLazySingleton<RecordTransaction>(() => RecordTransaction(sl()));
  sl.registerLazySingleton<UpdateTransactionStatus>(
    () => UpdateTransactionStatus(sl()),
  );
  sl.registerLazySingleton<GetHistory>(() => GetHistory(sl()));
  sl.registerLazySingleton<RefreshPendingTransactions>(
    () => RefreshPendingTransactions(sl()),
  );
  sl.registerLazySingleton<ClearHistory>(() => ClearHistory(sl()));
  sl.registerFactory<HistoryBloc>(
    () =>
        HistoryBloc(getHistory: sl(), refreshPending: sl(), clearHistory: sl()),
  );
}

/// Dio client for our own backend. In staging/prod it only talks HTTPS to a
/// server whose certificate matches a pin; dev (plain HTTP to localhost)
/// stays unpinned. RPC and wallet traffic use other clients on purpose.
Dio _createApiClient(AppConfig config) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  if (config.certificatePinningEnabled) {
    if (!config.apiBaseUrl.startsWith('https://')) {
      throw StateError('Pinned builds need an https API_BASE_URL.');
    }
    applyCertificatePinning(dio, CertificatePins.parse(config.apiCertSha256));
  }
  return dio;
}
