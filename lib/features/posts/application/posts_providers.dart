import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/posts_repository.dart';

/// PostsRepository provider。
final postsRepositoryProvider = Provider<PostsRepository>((ref) {
  return PostsRepository(ref.watch(dioClientProvider));
});
