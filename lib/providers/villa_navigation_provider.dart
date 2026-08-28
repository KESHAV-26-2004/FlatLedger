import 'package:flutter_riverpod/flutter_riverpod.dart';

final villaNavigationProvider =
NotifierProvider<VillaNavigationNotifier, int>(
  VillaNavigationNotifier.new,
);

class VillaNavigationNotifier extends Notifier<int> {

  @override
  int build() {
    return 0;
  }

  void setIndex(int index) {
    state = index;
  }
}