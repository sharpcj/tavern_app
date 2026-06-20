import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers.dart';
import '../data/albums_repository.dart';

final albumsRepositoryProvider = Provider<AlbumsRepository>((ref) => AlbumsRepository(ref.watch(dioClientProvider)));
