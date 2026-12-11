import 'package:flutter_bloc/flutter_bloc.dart';

import '../../global/storage/preferences_store.dart';

class CreatorAvatar extends Cubit<String> {
  CreatorAvatar(this.store) : super('blue');
  final PreferencesStore store;
  String get value => state;
  int _revision = 0;
  Future<void> restore() async {
    final revision = _revision;
    try {
      final saved = await store.readAvatar();
      if (!isClosed && revision == _revision && saved != null) emit(saved);
    } catch (_) {
      /* Keep the default if platform storage is unavailable. */
    }
  }

  Future<void> select(String choice) async {
    _revision++;
    emit(choice);
    await store.writeAvatar(choice);
  }
}
