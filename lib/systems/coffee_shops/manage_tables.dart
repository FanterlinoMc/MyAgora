import 'package:clowdstores/Widgets/adaptive_appbar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ManageTables extends StatelessWidget {
  const ManageTables({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AdaptiveAppBar(
        title: Text('Tables Management'),
        actions: [
          Padding(
              padding: const EdgeInsets.all(8.0),
              child: InkWell(
                onTap: () {context.push('/CreateTables');},
                child: Row(
                  children: [
                    Text(
                      'add Table',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                    ),
                    Icon(
                      Icons.add,
                      size: 30,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ],
                ),
              )),
        ],
      ),
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Center(
        child: Text(
          'Manage your coffee shop tables here',
          style: TextStyle(
            fontSize: 20,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
