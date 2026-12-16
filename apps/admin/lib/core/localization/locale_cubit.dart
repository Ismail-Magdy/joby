import 'dart:ui';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../storage/key_value_store.dart';

/// The selected UI language, remembered between visits.
class LocaleCubit extends Cubit<Locale> {
  LocaleCubit(this._store) : super(_initial(_store));

  static const String storageKey = 'joby.admin.locale';

  final KeyValueStore _store;

  static Locale _initial(KeyValueStore store) =>
      Locale(store.read(storageKey) == 'ar' ? 'ar' : 'en');

  void toggle() {
    final next = state.languageCode == 'en' ? 'ar' : 'en';
    emit(Locale(next));
    _store.write(storageKey, next);
  }
}
