import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import 'max_width_container_web.dart';
import 'right_sidebar_drawer.dart';
import 'theme_selector.dart';

class AppShell extends StatelessWidget {
  final Widget child;
  final String title;
  final bool? noFull;
  final bool? noHeader;
  final bool loggedIn;

  const AppShell({
    super.key,
    required this.child,
    required this.title,
    this.noFull,
    this.noHeader,
    required this.loggedIn,
  });

  IconData _themeIcon(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return Icons.light_mode_outlined;
      case ThemeMode.dark:
        return Icons.dark_mode_outlined;
      case ThemeMode.system:
        return Icons.brightness_auto;
    }
  }

  @override
  Widget build(BuildContext context) {
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
    final Brightness brightness = Theme.of(context).brightness;
    final SystemUiOverlayStyle overlayStyle =
        AppTheme.overlayStyleFor(brightness);
    final Color appBarBg =
        Theme.of(context).appBarTheme.backgroundColor ?? AppColors.primary500;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Title(
        title: 'Alert Zone - $title',
        color: AppColors.primary500,
        child: Scaffold(
          key: scaffoldKey,
          endDrawer: const RightSidebarDrawer(),
          appBar: AppBar(
            systemOverlayStyle: overlayStyle,
            backgroundColor: appBarBg,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(10),
              ),
            ),
            foregroundColor: Colors.white,
            centerTitle: true,
            title: InkWell(
              onTap: () {
                final String currentRoute =
                    GoRouter.of(context).state.matchedLocation;
                if (currentRoute != '/home') {
                  context.go('/home');
                }
              },
              child: SvgPicture.asset(
                "assets/images/logo.svg",
                height: 35,
              ),
            ),
            actions: <Widget>[
              AnimatedBuilder(
                animation: themeController,
                builder: (context, _) {
                  return IconButton(
                    tooltip: 'Alterar tema (Sistema / Claro / Escuro)',
                    icon: Icon(_themeIcon(themeController.themeMode)),
                    onPressed: () => showThemePickerSheet(context),
                  );
                },
              ),
              if (loggedIn)
                IconButton(
                  icon: const Icon(Icons.menu),
                  onPressed: () {
                    scaffoldKey.currentState!.openEndDrawer();
                  },
                )
              else
                TextButton(
                  onPressed: () {
                    GoRouter.of(context).goNamed('login');
                  },
                  child: const Row(
                    children: [
                      Text('LOGIN', style: TextStyle(color: Colors.white)),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward, color: Colors.white),
                    ],
                  ),
                ),
              const SizedBox(width: 8),
            ],
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              if (noFull == true) {
                return child;
              } else {
                return MaxWidthContainerWeb(
                  maxWidth: 800,
                  title: title,
                  child: child,
                );
              }
            },
          ),
        ),
      ),
    );
  }
}
