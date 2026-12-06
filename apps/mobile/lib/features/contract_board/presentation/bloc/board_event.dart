import 'package:equatable/equatable.dart';

sealed class BoardEvent extends Equatable {
  const BoardEvent();

  @override
  List<Object?> get props => [];
}

/// Load (or reload) the latest messages.
final class BoardRefreshed extends BoardEvent {
  const BoardRefreshed();
}

/// The user pressed "Post" with [text], from wallet address [from].
final class BoardMessageSubmitted extends BoardEvent {
  const BoardMessageSubmitted(this.text, {required this.from});

  final String text;
  final String from;

  @override
  List<Object?> get props => [text, from];
}

/// The UI showed the result of the last post; go back to idle.
final class BoardPostAcknowledged extends BoardEvent {
  const BoardPostAcknowledged();
}
