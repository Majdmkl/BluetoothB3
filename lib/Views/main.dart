import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Model/polar_repository.dart';
import '../Model/internal_sensor_repository.dart';
import '../ViewModels/home_view_model.dart';
import '../ViewModels/measurement_view_model.dart';
import 'home_page.dart';

void main() {
  runApp(const PolarApp());
}

class PolarApp extends StatelessWidget {
  const PolarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<PolarRepository>(
          create: (_) => PolarRepository(),
          dispose: (_, repo) => repo.dispose(),
        ),
        Provider<InternalSensorRepository>(
          create: (_) => InternalSensorRepository(),
          dispose: (_, repo) => repo.dispose(),
        ),
        ChangeNotifierProvider<HomeViewModel>(
          create: (context) =>
              HomeViewModel(context.read<PolarRepository>()),
        ),
        // 🔹 Global MeasurementViewModel – fortsätter även när man lämnar sidan
        ChangeNotifierProvider<MeasurementViewModel>(
          create: (context) => MeasurementViewModel(
            polarRepository: context.read<PolarRepository>(),
            internalRepository: context.read<InternalSensorRepository>(),
          ),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Polar Verity Sense – Lab B3',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: const HomePage(),
      ),
    );
  }
}
