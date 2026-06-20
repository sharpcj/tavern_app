import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers.dart';
import '../data/birthdays_repository.dart';

final birthdaysRepositoryProvider = Provider<BirthdaysRepository>((ref) => BirthdaysRepository(ref.watch(dioClientProvider)));
