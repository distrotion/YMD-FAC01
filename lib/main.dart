import 'package:flutter/material.dart';
import 'styles/plating_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

//--------------------------------------

import 'bloc/Observe/appBlocObserver.dart';
import 'bloc/Cubit/Rebuild.dart';
import 'mainBody.dart';
import 'page/09LINEMONITOR/LineMonitormain.dart';

//--------------------------------------

void main() {
  BlocOverrides.runZoned(
    () => runApp(const MyApp()),
    blocObserver: AppBlocObserver(),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(providers: [
      BlocProvider<BlocPageRebuild>(
        create: (BuildContext context) =>
            BlocPageRebuild(), //For rebuild only page inside without app bar/left menu
      ),
    ], child: const MainContext());
  }
}

final String? _tvLine = Uri.base.queryParameters['tv'];

class MainContext extends StatelessWidget {
  const MainContext({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BlocPageRebuild, bool>(
      builder: (_, e) {
        return MaterialApp(
          title: 'Yamato Denki Fac01',
          theme: ThemeData(
            fontFamily: PlatingText.family,
            colorScheme: ColorScheme.fromSeed(seedColor: PlatingColors.ink),
            scaffoldBackgroundColor: PlatingColors.floor,
          ),
          debugShowCheckedModeBanner: false,
          // `?tv=AUTOTIN` / `?tv=GAMA`: the line monitor alone, for a wall screen
          home: _tvLine == null ? const MainBlocRebuild() : LineMonitorTvScreen(line: _tvLine!),
        );
      },
    );
  }
}
