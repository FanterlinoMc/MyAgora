import 'package:clowdstores/Widgets/adaptive_appbar.dart';
import 'package:flutter/material.dart';

class CreateTables extends StatelessWidget {
  const CreateTables({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
     backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AdaptiveAppBar(
        title: const Text('Create Tables'),
      ),
      body: const Center(
        child: Text('Table creation logic goes here'),
      ),
    );
  }
}
