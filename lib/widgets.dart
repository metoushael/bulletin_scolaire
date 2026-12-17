import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
//  Design system « Bulletin Scolaire » : ambre et albâtre, coins arrondis
// ---------------------------------------------------------------------------

const Color kPrimary = Color(0xFF7C5800); // ambre profond (texte, états)
const Color kAmber = Color(0xFFF7B731); // ambre doré (actions, sélection)
const Color kOnAmber = Color(0xFF271900);
const Color kOlive = Color(0xFF546500);
const Color kOliveBar = Color(0xFF7B8F2C);
const Color kOliveContainer = Color(0xFFD6ED7E);
const Color kTerra = Color(0xFF84523E);
const Color kTerraContainer = Color(0xFFFFDBCF);
const Color kBlush = Color(0xFFF8E1E4);
const Color kOnBlush = Color(0xFF3B2D2F);
const Color kLavender = Color(0xFFE5DDF9);
const Color kOnLavender = Color(0xFF1D192D);
const Color kSand = Color(0xFFDDD3C6);
const Color kOnSand = Color(0xFF362F27);
const Color kError = Color(0xFFBA1A1A);

const Color kBg = Color(0xFFF6F4EF); // fond
const Color kCard = Color(0xFFFFFFFF); // cartes
const Color kLow = Color(0xFFFBF9F5); // champs de saisie
const Color kContainer = Color(0xFFEFECE4); // conteneurs, en-têtes de tableau
const Color kInk = Color(0xFF1F1B14); // texte principal
const Color kInkVar = Color(0xFF504534); // texte secondaire
const Color kOutline = Color(0xFF827562);
const Color kOutlineVar = Color(0xFFD4C4AE);

const double kRadius = 14; // champs
const double kRadiusMd = 18; // encarts
const double kRadiusLg = 24; // cartes
const double kRadiusXl = 28;
const double kPageMargin = 20;

/// Titres et grands chiffres : Rubik.
const TextStyle kHeadline = TextStyle(
  fontFamily: 'Rubik',
  fontWeight: FontWeight.w600,
  color: kInk,
  fontFeatures: [FontFeature.tabularFigures()],
);

/// Texte courant et libellés : Plus Jakarta Sans.
const TextStyle kBody = TextStyle(
  fontFamily: 'PlusJakartaSans',
  color: kInk,
  fontFeatures: [FontFeature.tabularFigures()],
);

const List<BoxShadow> kSoftShadow = [
  BoxShadow(color: Color(0x0A1F1B14), blurRadius: 12, offset: Offset(0, 2)),
];

InputDecoration inputDeco(String label, {String? hint}) {
  final base = OutlineInputBorder(
    borderRadius: BorderRadius.circular(kRadius),
    borderSide: const BorderSide(color: kOutlineVar),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    isDense: true,
    filled: true,
    fillColor: kLow,
    labelStyle: const TextStyle(color: kInkVar),
    border: base,
    enabledBorder: base,
    focusedBorder: base.copyWith(
      borderSide: const BorderSide(color: kPrimary, width: 1.6),
    ),
  );
}

/// Zone centrale limitée en largeur, défilable.
class PageBody extends StatelessWidget {
  final List<Widget> children;
  const PageBody({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(kPageMargin, 12, kPageMargin, 120),
          children: children,
        ),
      ),
    );
  }
}

class PageTitle extends StatelessWidget {
  final String text;
  final String? sub;
  const PageTitle(this.text, {super.key, this.sub});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20, top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text,
              style: kHeadline.copyWith(
                  fontSize: 32, height: 38 / 32, letterSpacing: -0.25)),
          if (sub != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(sub!,
                  style: kBody.copyWith(
                      fontSize: 14, height: 20 / 14, color: kInkVar)),
            ),
        ],
      ),
    );
  }
}

/// Carte blanche arrondie avec titre, sans bordure : la hiérarchie vient du contraste tonal.
class Panel extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? action;
  const Panel({super.key, required this.title, required this.child, this.action});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(kRadiusLg),
        boxShadow: kSoftShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title,
                    style: kHeadline.copyWith(fontSize: 22, height: 28 / 22)),
              ),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// Pastille ronde avec les initiales d'un élève, aux teintes pastel du système.
class InitialsAvatar extends StatelessWidget {
  final String name;
  final int index;
  final double size;
  const InitialsAvatar(this.name, this.index, {super.key, this.size = 40});

  static const _bg = [kBlush, kLavender, kSand, kOliveContainer, kTerraContainer];
  static const _fg = [kOnBlush, kOnLavender, kOnSand, Color(0xFF171E00), Color(0xFF341104)];

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    var initials = '';
    if (parts.isNotEmpty) initials += parts.first[0];
    if (parts.length > 1) initials += parts[1][0];
    final k = index % _bg.length;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: _bg[k], shape: BoxShape.circle),
      child: Text(initials.toUpperCase(),
          style: kBody.copyWith(
              fontSize: size * 0.34, fontWeight: FontWeight.w700, color: _fg[k])),
    );
  }
}

/// Champ de texte qui garde son propre contrôleur.
class SettingField extends StatefulWidget {
  final String label;
  final String value;
  final double width;
  final ValueChanged<String> onChanged;
  const SettingField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.width = 260,
  });

  @override
  State<SettingField> createState() => _SettingFieldState();
}

class _SettingFieldState extends State<SettingField> {
  late final TextEditingController c = TextEditingController(text: widget.value);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      child: TextField(
        controller: c,
        decoration: inputDeco(widget.label),
        onChanged: widget.onChanged,
      ),
    );
  }
}

Future<bool> confirmDialog(BuildContext context, String title, String message,
    {String ok = 'Confirmer'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: kCard,
      surfaceTintColor: Colors.transparent,
      title: Text(title, style: kHeadline.copyWith(fontSize: 22)),
      content: Text(message, style: kBody.copyWith(color: kInkVar)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler')),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true), child: Text(ok)),
      ],
    ),
  );
  return r ?? false;
}
