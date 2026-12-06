import 'package:equatable/equatable.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/board_message.dart';

/// Where the "post a message" flow is.
enum PostStatus {
  idle,

  /// Waiting for the user to approve in the wallet app.
  awaitingWallet,

  /// Sent; waiting for the network to include it in a block.
  confirming,

  success,
  failed,
}

class BoardState extends Equatable {
  const BoardState({
    this.messages = const [],
    this.isLoading = false,
    this.loadFailure,
    this.postStatus = PostStatus.idle,
    this.postFailure,
    this.transactionHash,
  });

  final List<BoardMessage> messages;
  final bool isLoading;
  final Failure? loadFailure;
  final PostStatus postStatus;
  final Failure? postFailure;
  final String? transactionHash;

  bool get isPosting =>
      postStatus == PostStatus.awaitingWallet ||
      postStatus == PostStatus.confirming;

  /// Explicit nulls are needed (clearing a failure), so failures use a
  /// wrapper-free approach: pass `clearLoadFailure` / `clearPostFailure`.
  BoardState copyWith({
    List<BoardMessage>? messages,
    bool? isLoading,
    Failure? loadFailure,
    bool clearLoadFailure = false,
    PostStatus? postStatus,
    Failure? postFailure,
    bool clearPostFailure = false,
    String? transactionHash,
    bool clearTransactionHash = false,
  }) {
    return BoardState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      loadFailure: clearLoadFailure ? null : loadFailure ?? this.loadFailure,
      postStatus: postStatus ?? this.postStatus,
      postFailure: clearPostFailure ? null : postFailure ?? this.postFailure,
      transactionHash: clearTransactionHash
          ? null
          : transactionHash ?? this.transactionHash,
    );
  }

  @override
  List<Object?> get props => [
    messages,
    isLoading,
    loadFailure,
    postStatus,
    postFailure,
    transactionHash,
  ];
}
