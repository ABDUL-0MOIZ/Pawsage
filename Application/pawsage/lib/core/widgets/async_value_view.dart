import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/app_exception.dart';
import 'error_view.dart';
import 'paw_loader.dart';

/// Har provider wali screen mein loading / error / data ek hi jagah.
///
///   AsyncValueView(
///     value: ref.watch(petsProvider),
///     onRetry: () => ref.invalidate(petsProvider),
///     loading: () => AppSkeleton(isLoading: true, child: PetList(pets: dummy)),
///     data: (pets) => PetList(pets: pets),
///   )
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    this.loading,
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final Widget Function()? loading;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: data,
      loading: loading ?? () => const Center(child: PawLoader()),
      error: (e, _) => ErrorView(
        message: AppException.from(e).message,
        onRetry: onRetry,
      ),
    );
  }
}
