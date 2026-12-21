import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/study.dart';
import 'user_providers.dart';

final studyProvider = StreamProvider.autoDispose.family<Data, String>(
  (ref, id) =>
      ref.watch(userRepositoryProvider)?.watchStudy(id) ?? Stream.value({}),
);
