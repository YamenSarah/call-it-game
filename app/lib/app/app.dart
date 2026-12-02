import 'package:app/app/brand.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/data/case_repository.dart';
import 'package:app/daily_case/view/case_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget. Repositories are injected so tests can pass fakes.
class App extends StatelessWidget {
  const new({required this.caseRepository, super.key});

  final CaseRepository caseRepository;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: caseRepository,
      child: BlocProvider(
        create: (_) =>
            CaseBloc(repository: caseRepository)..add(const CaseRequested()),
        child: MaterialApp(
          title: kGameName,
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: const CasePage(),
        ),
      ),
    );
  }
}

/// Night-shift palette from the GDD. Amber means "you can act on this".
ThemeData buildTheme() => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF1A2630),
    brightness: Brightness.dark,
    primary: const Color(0xFFF0B44C),
    onPrimary: const Color(0xFF1A2630),
    error: const Color(0xFFFF6B5E),
  ),
);
