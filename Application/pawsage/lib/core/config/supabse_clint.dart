
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Poori app mein Supabase ka ek hi client, Riverpod se mile ga.
final supabaseProvider = Provider<SupabaseClient>(
      (ref) => Supabase.instance.client,
);