import 'package:bloc_test/bloc_test.dart';
import 'package:etched/core/chain/transaction_status.dart';
import 'package:etched/core/di/service_locator.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/features/history/domain/entities/transaction_record.dart';
import 'package:etched/features/history/presentation/bloc/history_bloc.dart';
import 'package:etched/features/history/presentation/bloc/history_event.dart';
import 'package:etched/features/history/presentation/bloc/history_state.dart';
import 'package:etched/features/history/presentation/pages/history_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockHistoryBloc extends MockBloc<HistoryEvent, HistoryState>
    implements HistoryBloc {}

const owner = '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359';

TransactionRecord record(String summary, TransactionStatus status) =>
    TransactionRecord(
      owner: owner,
      hash: '0x${summary.hashCode}',
      type: TransactionType.tokenTransfer,
      summary: summary,
      status: status,
      createdAt: DateTime(2026, 12, 6, 14, 5),
    );

void main() {
  late MockHistoryBloc bloc;

  setUpAll(() => registerFallbackValue(const HistoryLoadRequested(owner)));

  setUp(() {
    bloc = MockHistoryBloc();
    sl.registerFactory<HistoryBloc>(() => bloc);
  });

  tearDown(() => sl.reset());

  Future<void> pump(WidgetTester tester, HistoryState state) async {
    when(() => bloc.state).thenReturn(state);
    await tester.pumpWidget(const MaterialApp(home: HistoryPage(owner: owner)));
  }

  testWidgets('asks the bloc to load for the owner', (tester) async {
    await pump(tester, const HistoryState());

    verify(() => bloc.add(const HistoryLoadRequested(owner))).called(1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('empty list shows a hint and no clear button', (tester) async {
    await pump(tester, const HistoryState(hasLoaded: true));

    expect(find.text('No transactions yet.'), findsOneWidget);
    expect(find.byTooltip('Clear history'), findsNothing);
  });

  testWidgets('shows records with status and time', (tester) async {
    await pump(
      tester,
      HistoryState(
        hasLoaded: true,
        records: [
          record('Sent 5 ETCH to 0x5aAe…eaed', TransactionStatus.confirmed),
          record('Posted "gm"', TransactionStatus.pending),
        ],
      ),
    );

    expect(find.text('Sent 5 ETCH to 0x5aAe…eaed'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('2026-12-06 14:05'), findsNWidgets(2));
  });

  testWidgets('offline notice shows above the saved list', (tester) async {
    await pump(
      tester,
      HistoryState(
        hasLoaded: true,
        records: [record('Posted "gm"', TransactionStatus.pending)],
        failure: const NetworkFailure('Could not reach the network'),
      ),
    );

    expect(
      find.text('Could not reach the network Showing saved history.'),
      findsOneWidget,
    );
    expect(find.text('Posted "gm"'), findsOneWidget);
  });

  testWidgets('clear asks for confirmation, then dispatches', (tester) async {
    await pump(
      tester,
      HistoryState(
        hasLoaded: true,
        records: [record('Posted "gm"', TransactionStatus.confirmed)],
      ),
    );

    await tester.tap(find.byTooltip('Clear history'));
    await tester.pumpAndSettle();
    verifyNever(() => bloc.add(const HistoryClearRequested(owner)));

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    verify(() => bloc.add(const HistoryClearRequested(owner))).called(1);
  });

  testWidgets('cancel does not clear', (tester) async {
    await pump(
      tester,
      HistoryState(
        hasLoaded: true,
        records: [record('Posted "gm"', TransactionStatus.confirmed)],
      ),
    );

    await tester.tap(find.byTooltip('Clear history'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    verifyNever(() => bloc.add(const HistoryClearRequested(owner)));
  });
}
