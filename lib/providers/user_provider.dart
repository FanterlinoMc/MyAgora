import 'package:Myagoraz/Models/user.dart';
import 'package:Myagoraz/helpers/change_notifiiers.dart';
import 'package:flutter/material.dart';

class ChangeUserPro extends ChangeNotifier {
  late bool? _isUser = false;
  late String? _uid;
  // late String userName;
  // late String photoUrl;

  /* getters
   */
  bool get isUser => _isUser!;
  chageUser(bool value) async {
    // final prefs = await SharedPreferences.getInstance();
    // bool? isUser = await prefs.getBool('isUser');
    return _isUser = value;
  }

  changeUserid(String value) {
    _uid = value;
  }

  saveChanageUser() async {
    var newUser = ChangeUseModel(
      isUser: _isUser!,
      userId: _uid,
      // email: fUserE!,
      // userName: fUserN!,
      // photoUrl: fUserP!,
    );

    firestoreService.changeUser(newUser);
    notifyListeners();
  }

  updateChanageUser(
    bool isUser,
  ) async {
    var newUser = ChangeUseModel(
      isUser: isUser,

      // email: fUserE!,
      // userName: fUserN!,
      // photoUrl: fUserP!,
    );

    firestoreService.updateChangeuser(
      newUser,
      isUser,
    );
    _isUser = isUser;
    notifyListeners();
  }
}
