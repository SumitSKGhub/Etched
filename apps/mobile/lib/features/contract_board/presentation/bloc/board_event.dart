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

/// The user pressed "Post" with [text].
final class BoardMessageSubmitted extends BoardEvent {
  const BoardMessageSubmitted(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

/// The UI showed the result of the last post; go back to idle.
final class BoardPostAcknowledged extends BoardEvent {
  const BoardPostAcknowledged();
}
