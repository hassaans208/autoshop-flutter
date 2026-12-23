import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/router.dart';

void main() {
  runApp(const ProviderScope(child: AutoshopApp()));
}

class AutoshopApp extends ConsumerWidget {
  const AutoshopApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'AutoshopPro',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: router,
      // Dev-only: frame at a phone width when running as a web preview so
      // desktop-browser screenshots are representative of the real device.
      builder: kIsWeb
          ? (context, child) => Container(
                color: Colors.black,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 420,
                  child: MediaQuery(
                    data: MediaQuery.of(context).copyWith(size: const Size(420, 900)),
                    child: child!,
                  ),
                ),
              )
          : null,
    );
  }
}
