import 'dart:convert';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';

import '../excel_export.dart';
import '../models.dart';
import '../pdf_service.dart';
import '../share_service.dart';
import '../widgets.dart';
import 'pdf_screen.dart';

class BulletinsScreen extends StatelessWidget {
  const BulletinsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final list = List<Student>.from(app.students);
    return PageBody(children: [
      const PageTitle('Bulletins',
          sub: 'Un bulletin par élève, calculé à partir des cotes saisies.'),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          FilledButton.icon(
            onPressed: list.isEmpty
                ? null
                : () => openPdf(
                      context,
                      'Bulletins - ${app.info.className}',
                      'bulletins_${app.info.className}.pdf',
                      () => buildBulletinsPdf(app, list),
                    ),
            icon: const Icon(Icons.print_outlined),
            label: const Text('Tous les bulletins (PDF)'),
          ),
          OutlinedButton.icon(
            onPressed: list.isEmpty ? null : () => _exportExcel(context),
            icon: const Icon(Icons.table_chart_outlined),
            label: const Text("Exporter vers l'Excel de l'école"),
          ),
          OutlinedButton.icon(
            onPressed: list.isEmpty ? null : () => _shareAll(context, list),
            icon: const Icon(Icons.share_outlined),
            label: const Text('Partager tous (PDF)'),
          ),
          OutlinedButton.icon(
            onPressed: list.isEmpty ? null : () => _shareExcel(context),
            icon: const Icon(Icons.share_outlined),
            label: const Text("Partager l'Excel"),
          ),
        ],
      ),
      const SizedBox(height: 14),
      if (list.isNotEmpty) ...[
        const _ControlPanel(),
        const SizedBox(height: 14),
      ],
      if (list.isEmpty)
        const Panel(
          title: 'Élèves',
          child: Text("Aucun élève. Ajoutez-les dans l'onglet Classe."),
        ),
      for (var n = 0; n < list.length; n++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _StudentCard(n + 1, list[n]),
        ),
    ]);
  }
}

class _StudentCard extends StatelessWidget {
  final int n;
  final Student s;
  const _StudentCard(this.n, this.s);

  @override
  Widget build(BuildContext context) {
    final has = Calc.hasData(app, s.id, 8);
    final p = Calc.annualPct(app, s.id);
    final summary = has
        ? '${fmt(p)} %  ·  Place ${Calc.place(app, s.id, 8)}'
        : 'Total général : pas encore complet';
    final miss = Check.missingForStudent(app, s);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(kRadiusLg),
        boxShadow: kSoftShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialsAvatar(s.name, n - 1),
              const SizedBox(width: 12),
              Expanded(
                child: Text(s.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15)),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 52, top: 2),
            child: Text(miss > 0 ? '$summary  ·  $miss cotes manquantes' : summary,
                style: TextStyle(color: miss > 0 ? kTerra : Colors.black54)),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 52),
            child: Wrap(
              spacing: 12,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DropdownButton<String>(
                  value: s.decision,
                  items: const [
                    DropdownMenuItem(
                        value: 'auto', child: Text('Décision : automatique')),
                    DropdownMenuItem(value: 'passe', child: Text('Passe')),
                    DropdownMenuItem(value: 'double', child: Text('Double')),
                    DropdownMenuItem(value: 'echec', child: Text('A échoué')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      s.decision = v;
                      app.changed();
                    }
                  },
                ),
                OutlinedButton.icon(
                  onPressed: () => openPdf(
                    context,
                    s.name,
                    'bulletin_${s.name}.pdf',
                    () => buildBulletinsPdf(app, [s]),
                  ),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Aperçu / Imprimer'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _shareOne(context, s),
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: const Text('Partager'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Remplit le classeur Excel de l'école avec les élèves et les cotes, puis l'enregistre.
Future<void> _exportExcel(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final bytes = await buildFilledWorkbook(app);
    final name = 'Bulletin_${app.info.className}_${app.info.year}'
        .replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_');
    final path = await FileSaver.instance.saveFile(
      name: name,
      bytes: bytes,
      ext: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );
    messenger.showSnackBar(
        SnackBar(content: Text('Fichier Excel enregistré : $path${_unmappedNote()}')));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Export impossible : $e')));
  }
}

String _unmappedNote() {
  final n = app.courses.where((c) => c.active && !kSheetOf.containsKey(c.id)).length;
  if (n == 0) return '';
  return "\n$n cours ne figurent pas dans le modèle de l'école : ils ne sont pas dans l'Excel.";
}

Future<void> _shareOne(BuildContext context, Student s) async {
  final bytes = await buildBulletinsPdf(app, [s]);
  if (!context.mounted) return;
  await shareBytes(
    context,
    bytes,
    'Bulletin_${safeFileName(s.name)}.pdf',
    'application/pdf',
    text: 'Bulletin de ${s.name} - ${app.info.className} - ${app.info.school}',
  );
}

Future<void> _shareAll(BuildContext context, List<Student> list) async {
  final bytes = await buildBulletinsPdf(app, list);
  if (!context.mounted) return;
  await shareBytes(
    context,
    bytes,
    'Bulletins_${safeFileName(app.info.className)}.pdf',
    'application/pdf',
    text: 'Bulletins ${app.info.className} - ${app.info.school}',
  );
}

Future<void> _shareExcel(BuildContext context) async {
  try {
    final bytes = await buildFilledWorkbook(app);
    if (!context.mounted) return;
    await shareBytes(
      context,
      bytes,
      'Bulletin_${safeFileName(app.info.className)}.xlsx',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      text: 'Classeur Excel ${app.info.className} - ${app.info.school}',
    );
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Export impossible : $e')));
    }
  }
}

/// Contrôle avant impression : cotes manquantes par cours.
class _ControlPanel extends StatelessWidget {
  const _ControlPanel();

  @override
  Widget build(BuildContext context) {
    final all = Check.overall(app);
    final done = all.missing == 0;
    final rows = <Widget>[];
    for (final id in Check.courseIds(app)) {
      final c = Check.course(app, id);
      if (c.missing == 0) continue;
      rows.add(InkWell(
        borderRadius: BorderRadius.circular(kRadius),
        onTap: () {
          app.selectedCourse = id;
          app.changed();
          navIndex.value = 1;
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(Check.courseName(app, id),
                    style: kBody.copyWith(fontWeight: FontWeight.w600)),
              ),
              Text('${c.missing} manquantes',
                  style: kBody.copyWith(fontSize: 13, color: kTerra)),
              const Icon(Icons.chevron_right, size: 20, color: kInkVar),
            ],
          ),
        ),
      ));
    }
    return Panel(
      title: 'Contrôle avant impression',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(done ? Icons.check_circle_outline : Icons.pending_actions_outlined,
                  color: done ? kOlive : kPrimary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  done
                      ? 'Toutes les cotes sont saisies : les bulletins sont complets.'
                      : '${all.percent} % des cotes saisies, ${all.missing} manquantes.',
                  style: kBody.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(9999),
            child: LinearProgressIndicator(
              value: all.ratio,
              minHeight: 8,
              backgroundColor: kContainer,
              color: done ? kOlive : kAmber,
            ),
          ),
          if (!done) ...[
            const SizedBox(height: 8),
            ...rows,
          ],
        ],
      ),
    );
  }
}
