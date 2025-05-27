import 'package:clowdstores/Widgets/button.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'text-styles.dart';

class ComingSoon extends StatelessWidget {
  const ComingSoon({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: appBarColor,
      title: Text(
        "Coming soon",
        style: appBarTitle,
      ),
      content: Text(
        "Coming soon in the next update",
        style: bodyLarge.copyWith(color: Colors.white),
      ),
    );
  }
}

class Exption extends StatelessWidget {
  final String erorr;
  const Exption({
    super.key,
    required this.erorr,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: appBarColor,
      title: Text(
        "Something went wrong",
        style: appBarTitle,
      ),
      content: Text(
        erorr,
        style: bodyLarge.copyWith(color: Colors.white),
      ),
    );
  }
}

///?PostOption//////////////////////////////////////////////
class PostOption extends StatefulWidget {
  final String storeId;
  const PostOption({
    super.key,
    required this.storeId,
  });

  @override
  State<PostOption> createState() => _PostOptionState();
}

// final TextEditingController numberController = TextEditingController();

class _PostOptionState extends State<PostOption> {
  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      //  final order = ref.read(orderNotifer);
      // final isUser = ref.read(orderNotifer);
      return Dialog(
        backgroundColor: Colors.white,
        // title: Text(
        //   "Enter your Phone number",
        //   style: TextStyle(color: Colors.white),
        // ),
        child: SizedBox(
          width: 400,
          height: 400,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text(
                "Edit Post",
                style: headingMedium.copyWith(color: appBarColor),
              ),
              Text(
                "Save Post",
                style: headingMedium.copyWith(color: appBarColor),
              ),
              Text(
                "Delete Post",
                style: headingMedium.copyWith(color: appBarColor),
              ),
              CloudButton(
                  name: "done",
                  onPressed: () {
                    //context.push('/');
                    //  order.saveOrder(widget.storeId);
                    Navigator.pop(context);
                  })
            ],
          ),
        ),
      );
    });
  }
}

class ClowdSliverAppBar extends StatelessWidget {
  late final Widget? title;
  ClowdSliverAppBar({super.key, this.title});
  final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  void showSnackBar({required String message, int duration = 5}) {
    scaffoldMessengerKey.currentState?.removeCurrentSnackBar();
    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: Duration(seconds: duration),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      centerTitle: true,
      title: title,
      leading: const SizedBox.shrink(),
      backgroundColor: kIsWeb ? Colors.white : appBarColor,
    );
  }
}
