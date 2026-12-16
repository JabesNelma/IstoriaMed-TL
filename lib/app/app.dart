import 'package:flutter/material.dart';
import 'package:istoriamed_tl/core/constants/app_constants.dart';

class IstoriaMedApp extends StatelessWidget {
  const IstoriaMedApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      home: const _BaselineHomePage(),
    );
  }
}

class _BaselineHomePage extends StatelessWidget {
  const _BaselineHomePage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text(AppConstants.appName),
            SizedBox(height: 8),
            Text(AppConstants.demoLabel),
          ],
        ),
      ),
    );
  }
}
