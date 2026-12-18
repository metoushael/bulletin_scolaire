import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'models.dart';
import 'screens/bulletins_screen.dart';
import 'screens/class_screen.dart';
import 'screens/marks_screen.dart';
import 'screens/palmares_screen.dart';
import 'screens/settings_screen.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await app.load();
  runApp(const BulletinApp());
}

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: kPrimary,
    onPrimary: Colors.white,
    primaryContainer: kAmber,
    onPrimaryContainer: kOnAmber,
    secondary: kOlive,
    onSecondary: Colors.white,
    secondaryContainer: kOliveContainer,
    onSecondaryContainer: Color(0xFF171E00),
    tertiary: kTerra,
    onTertiary: Colors.white,
    tertiaryContainer: kTerraContainer,
    onTertiaryContainer: Color(0xFF341104),
    error: kError,
    onError: Colors.white,
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
    surface: kBg,
    onSurface: kInk,
    onSurfaceVariant: kInkVar,
    outline: kOutline,
    outlineVariant: kOutlineVar,
    surfaceContainerLowest: kCard,
    surfaceContainerLow: kLow,
    surfaceContainer: kContainer,
    surfaceContainerHigh: Color(0xFFE6E2D8),
    surfaceContainerHighest: Color(0xFFDDD8CC),
    shadow: Colors.black,
    scrim: Colors.black,
    surfaceTint: Colors.transparent,
    inverseSurface: kInk,
    onInverseSurface: kBg,
    inversePrimary: kAmber,
  );
  const pill = StadiumBorder();
  const label = TextStyle(
      fontFamily: 'PlusJakartaSans', fontSize: 14, fontWeight: FontWeight.w600);
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: kBg,
    fontFamily: 'PlusJakartaSans',
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kAmber,
        foregroundColor: kOnAmber,
        shape: pill,
        textStyle: label,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kInk,
        side: const BorderSide(color: kOutlineVar),
        shape: pill,
        textStyle: label,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: kPrimary,
        shape: pill,
        textStyle: label,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: kInk,
      contentTextStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans', fontSize: 14, color: kBg),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius)),
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme
        .apply(fontFamily: 'PlusJakartaSans', bodyColor: kInk, displayColor: kInk),
  );
}

class BulletinApp extends StatelessWidget {
  const BulletinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BSchool',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const Shell(),
    );
  }
}

class _Dest {
  final String label;
  final IconData icon;
  final IconData iconOn;
  const _Dest(this.label, this.icon, this.iconOn);
}

const List<_Dest> _dests = [
  _Dest('Classe', Icons.groups_outlined, Icons.groups),
  _Dest('Cotes', Icons.edit_note_outlined, Icons.edit_note),
  _Dest('Bulletins', Icons.description_outlined, Icons.description),
  _Dest('Palmarès', Icons.format_list_numbered, Icons.format_list_numbered),
  _Dest('Réglages', Icons.settings_outlined, Icons.settings),
];

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int get index => navIndex.value;

  @override
  void initState() {
    super.initState();
    navIndex.addListener(_onNav);
  }

  void _onNav() => setState(() {});

  @override
  void dispose() {
    navIndex.removeListener(_onNav);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final wide = MediaQuery.of(context).size.width >= 840;
        const pages = <Widget>[
          ClassScreen(),
          MarksScreen(),
          BulletinsScreen(),
          PalmaresScreen(),
          SettingsScreen(),
        ];
        if (wide) {
          return Scaffold(
            backgroundColor: kBg,
            body: Row(
              children: [
                _Sidebar(index: index, onSelect: (i) => navIndex.value = i),
                Expanded(child: SafeArea(child: pages[index])),
              ],
            ),
          );
        }
        return Scaffold(
          backgroundColor: kBg,
          extendBody: true,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                const _MobileHeader(),
                Expanded(child: pages[index]),
              ],
            ),
          ),
          bottomNavigationBar: _FloatingBar(
              index: index, onSelect: (i) => navIndex.value = i),
        );
      },
    );
  }
}

class _Logo extends StatelessWidget {
  final double size;
  const _Logo({this.size = 40});

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/brand/symbol.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      );
}

class _MobileHeader extends StatelessWidget {
  const _MobileHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPageMargin, 12, kPageMargin, 4),
      child: Row(
        children: [
          const _Logo(size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.info.school,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: kHeadline.copyWith(fontSize: 18, height: 24 / 18)),
                Text('Année scolaire ${app.info.year}  ·  ${app.info.className}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: kBody.copyWith(
                        fontSize: 12, fontWeight: FontWeight.w500, color: kInkVar)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Barre de navigation flottante : l'élément actif s'étend en pastille ambre.
class _FloatingBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  const _FloatingBar({required this.index, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(9999),
            boxShadow: const [
              BoxShadow(color: Color(0x141F1B14), blurRadius: 24, offset: Offset(0, 8)),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < _dests.length; i++)
                _NavPill(
                  dest: _dests[i],
                  selected: i == index,
                  showLabel: i == index,
                  onTap: () => onSelect(i),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavPill extends StatelessWidget {
  final _Dest dest;
  final bool selected;
  final bool showLabel;
  final VoidCallback onTap;
  const _NavPill({
    required this.dest,
    required this.selected,
    required this.showLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: dest.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(horizontal: showLabel ? 16 : 12, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? kAmber : Colors.transparent,
            borderRadius: BorderRadius.circular(9999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(selected ? dest.iconOn : dest.icon,
                  size: 22, color: selected ? kOnAmber : kInkVar),
              if (showLabel) ...[
                const SizedBox(width: 6),
                Text(dest.label,
                    style: kBody.copyWith(
                        fontSize: 14, fontWeight: FontWeight.w600, color: kOnAmber)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Barre latérale du bureau (260 px).
class _Sidebar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  const _Sidebar({required this.index, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      color: kBg,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const _Logo(size: 44),
              const SizedBox(width: 12),
              Text('BSchool', style: kHeadline.copyWith(fontSize: 24)),
            ],
          ),
          const SizedBox(height: 28),
          for (var i = 0; i < _dests.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _SideItem(
                dest: _dests[i],
                selected: i == index,
                onTap: () => onSelect(i),
              ),
            ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.circular(kRadiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.info.school,
                    style: kBody.copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('${app.info.className}  ·  ${app.info.year}',
                    style: kBody.copyWith(fontSize: 12, color: kInkVar)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SideItem extends StatelessWidget {
  final _Dest dest;
  final bool selected;
  final VoidCallback onTap;
  const _SideItem({required this.dest, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: selected ? kAmber : Colors.transparent,
          borderRadius: BorderRadius.circular(9999),
        ),
        child: Row(
          children: [
            Icon(selected ? dest.iconOn : dest.icon,
                size: 22, color: selected ? kOnAmber : kInkVar),
            const SizedBox(width: 12),
            Text(dest.label,
                style: kBody.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: selected ? kOnAmber : kInk)),
          ],
        ),
      ),
    );
  }
}
