import 'dart:ui';

import 'package:flutter_bloc/flutter_bloc.dart';

/// The selected UI language. Not persisted yet.
class LocaleCubit extends Cubit<Locale> {
  LocaleCubit() : super(const Locale('en'));

  void toggle() => emit(
    state.languageCode == 'en' ? const Locale('ar') : const Locale('en'),
  );
}
