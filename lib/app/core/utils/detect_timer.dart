import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';

detectOnTap() {
  final SingletonTimer time = SingletonTimer();

  time.stopTimer();
  if (LocalData.getIsAutoLockEnabled) {
    time.resetTimer(LocalData.getIsSec.toInt());
  }
}
