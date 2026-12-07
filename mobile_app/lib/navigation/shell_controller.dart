import 'package:flutter/foundation.dart';

/// Which bottom-navigation tab is selected. Other screens use it to jump tabs.
class ShellController extends ChangeNotifier {
  int index = 0;
  static const home = 0, chat = 1, voice = 2, tools = 3, profile = 4;
  void go(int i) {
    if (i == index) return;
    index = i;
    notifyListeners();
  }
}
