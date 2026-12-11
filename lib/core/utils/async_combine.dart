import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Combines several [AsyncValue]s: error if any failed, loading while any is
/// loading, otherwise `data` with [combine]'s result.
AsyncValue<R> combineAsync<R>(
  List<AsyncValue<Object?>> values,
  R Function() combine,
) {
  for (final v in values) {
    if (v.hasError) return AsyncValue.error(v.error!, v.stackTrace!);
  }
  if (values.any((v) => !v.hasValue)) return const AsyncValue.loading();
  return AsyncValue.data(combine());
}
