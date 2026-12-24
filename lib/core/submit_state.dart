import 'api/api_exception.dart';

/// Where a form stands that waits for the server.
class SubmitState {
  const SubmitState({this.busy = false, this.done = false, this.error});

  final bool busy;
  final bool done;
  final ApiException? error;
}
