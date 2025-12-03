import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Model/polar_repository.dart';
import '../ViewModels/home_view_model.dart';
import 'home_page.dart';

void main() {
  runApp(const ShoulderPolarApp());
}

class ShoulderPolarApp extends StatelessWidget {
  const ShoulderPolarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<PolarRepository>(
          create: (_) => PolarRepository(),
          dispose: (_, repo) => repo.dispose(),
        ),
        ChangeNotifierProvider<HomeViewModel>(
          create: (context) =>
              HomeViewModel(context.read<PolarRepository>()),
        ),
      ],
      child: MaterialApp(
        title: 'Shoulder Polar Lab',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: const HomePage(),
      ),
    );
  }
}
