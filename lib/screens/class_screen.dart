import 'package:flutter/material.dart';

import '../excel_import.dart';
import '../models.dart';
import '../widgets.dart';

class ClassScreen extends StatelessWidget {
  const ClassScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final i = app.info;
    final r = app.revision;

    Widget f(String label, String value, void Function(String) set,
        {double w = 260}) {
      return SettingField(
        key: ValueKey('$label-$r'),
        label: label,
        value: value,
        width: w,
        onChanged: (v) {
          set(v);
          app.changed();
        },
      );
    }

    return PageBody(children: [
      const PageTitle('Classe et élèves',
          sub: 'Renseignements repris sur chaque bulletin.'),
      Panel(
        title: 'Classes',
        action: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => importExcelFlow(context),
              icon: const Icon(Icons.upload_file_outlined, size: 18),
              label: const Text('Importer depuis Excel'),
            ),
            FilledButton.icon(
              onPressed: () => showAddClassDialog(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Nouvelle classe'),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in app.classes)
                  ChoiceChip(
                    showCheckmark: false,
                    selected: c.id == app.activeId,
                    onSelected: (_) => app.switchClass(c.id),
                    selectedColor: kAmber,
                    backgroundColor: kContainer,
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                    label: Text(
                      '${c.info.className}  ·  ${c.students.length} élèves',
                      style: kBody.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: c.id == app.activeId ? kOnAmber : kInk,
                      ),
                    ),
                  ),
              ],
            ),
            if (app.classes.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TextButton.icon(
                  onPressed: () async {
                    final ok = await confirmDialog(
                      context,
                      'Supprimer cette classe ?',
                      'La classe « ${app.info.className} », ses élèves et ses cotes seront supprimés. Les autres classes ne sont pas touchées.',
                      ok: 'Supprimer',
                    );
                    if (ok) app.deleteCurrentClass();
                  },
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text('Supprimer la classe « ${app.info.className} »'),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Panel(
        title: 'Renseignements généraux',
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            f('École', i.school, (v) => i.school = v),
            f('Code', i.code, (v) => i.code = v, w: 160),
            f('Province', i.province, (v) => i.province = v),
            f('Ville', i.city, (v) => i.city = v),
            f('Commune / Territoire', i.commune, (v) => i.commune = v),
            f('Année scolaire', i.year, (v) => i.year = v, w: 160),
            f('Classe', i.className, (v) => i.className = v, w: 160),
            f('Titulaire de la classe', i.teacher, (v) => i.teacher = v),
            f('Intitulé sur le bulletin', i.title, (v) => i.title = v, w: 420),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Panel(
        title: 'Liste des élèves (${app.students.length})',
        action: Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => showBulkDialog(context),
              icon: const Icon(Icons.playlist_add, size: 18),
              label: const Text('Ajouter une liste'),
            ),
            FilledButton.icon(
              onPressed: () => showStudentDialog(context),
              icon: const Icon(Icons.person_add_alt, size: 18),
              label: const Text('Ajouter'),
            ),
          ],
        ),
        child: app.students.isEmpty
            ? const Text(
                'Aucun élève pour le moment. Ajoutez-les un par un ou collez toute la liste de la classe.')
            : Column(
                children: [
                  for (var n = 0; n < app.students.length; n++)
                    _StudentRow(n + 1, app.students[n]),
                ],
              ),
      ),
    ]);
  }
}

class _StudentRow extends StatelessWidget {
  final int n;
  final Student s;
  const _StudentRow(this.n, this.s);

  @override
  Widget build(BuildContext context) {
    final details = [
      if (s.sex.isNotEmpty) s.sex,
      if (s.birthPlace.isNotEmpty) s.birthPlace,
      if (s.birthDate.isNotEmpty) s.birthDate,
      if (s.permNo.isNotEmpty) 'N° perm. ${s.permNo}',
    ].join('  ·  ');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: kLow,
        borderRadius: BorderRadius.circular(kRadiusMd),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading: InitialsAvatar(s.name, n - 1),
        title: Text(s.name,
            style: kBody.copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
        subtitle: details.isEmpty
            ? Text('Élève n° $n', style: kBody.copyWith(fontSize: 12, color: kInkVar))
            : Text('N° $n  ·  $details',
                style: kBody.copyWith(fontSize: 12, color: kInkVar)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Modifier',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => showStudentDialog(context, student: s),
            ),
            IconButton(
              tooltip: 'Supprimer',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final ok = await confirmDialog(
                  context,
                  'Supprimer cet élève ?',
                  'Les cotes de ${s.name} seront aussi supprimées.',
                  ok: 'Supprimer',
                );
                if (ok) app.removeStudent(s);
              },
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showStudentDialog(BuildContext context, {Student? student}) async {
  final name = TextEditingController(text: student?.name ?? '');
  final place = TextEditingController(text: student?.birthPlace ?? '');
  final date = TextEditingController(text: student?.birthDate ?? '');
  final perm = TextEditingController(text: student?.permNo ?? '');
  final idNo = TextEditingController(text: student?.idNo ?? '');
  var sex = student?.sex ?? '';

  Widget gap() => const SizedBox(height: 10);

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
      backgroundColor: kCard,
      surfaceTintColor: Colors.transparent,
        title: Text(student == null ? 'Nouvel élève' : "Modifier l'élève"),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: name,
                  textCapitalization: TextCapitalization.characters,
                  decoration: inputDeco('Noms et post-noms'),
                ),
                gap(),
                SegmentedButton<String>(
                  emptySelectionAllowed: true,
                  segments: const [
                    ButtonSegment(value: 'M', label: Text('Masculin')),
                    ButtonSegment(value: 'F', label: Text('Féminin')),
                  ],
                  selected: sex.isEmpty ? <String>{} : {sex},
                  onSelectionChanged: (s) =>
                      setS(() => sex = s.isEmpty ? '' : s.first),
                ),
                gap(),
                TextField(
                    controller: place, decoration: inputDeco('Lieu de naissance')),
                gap(),
                TextField(
                    controller: date,
                    decoration: inputDeco('Date de naissance', hint: 'JJ/MM/AAAA')),
                gap(),
                TextField(controller: perm, decoration: inputDeco('N° permanent')),
                gap(),
                TextField(
                    controller: idNo, decoration: inputDeco('N° d\'identification')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Enregistrer')),
        ],
      ),
    ),
  );

  if (ok == true && name.text.trim().isNotEmpty) {
    if (student == null) {
      app.addStudent(Student(
        id: app.newId(),
        name: name.text.trim(),
        sex: sex,
        birthPlace: place.text.trim(),
        birthDate: date.text.trim(),
        permNo: perm.text.trim(),
        idNo: idNo.text.trim(),
      ));
    } else {
      student.name = name.text.trim();
      student.sex = sex;
      student.birthPlace = place.text.trim();
      student.birthDate = date.text.trim();
      student.permNo = perm.text.trim();
      student.idNo = idNo.text.trim();
      app.sortStudents();
      app.changed();
    }
  }
}

Future<void> showBulkDialog(BuildContext context) async {
  final c = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: kCard,
      surfaceTintColor: Colors.transparent,
      title: const Text('Ajouter une liste d\'élèves'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
                'Un élève par ligne : NOM ET POST-NOM ; SEXE (M ou F). Le sexe est facultatif.'),
            const SizedBox(height: 10),
            TextField(
              controller: c,
              maxLines: 10,
              minLines: 6,
              decoration: inputDeco('Liste', hint: 'AISHA RADJABU;F'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler')),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ajouter')),
      ],
    ),
  );
  if (ok != true) return;
  for (final line in c.text.split('\n')) {
    final t = line.trim();
    if (t.isEmpty) continue;
    final parts = t.split(RegExp(r'[;,\t]'));
    final name = parts.first.trim();
    if (name.isEmpty) continue;
    var sex = '';
    if (parts.length > 1) {
      final x = parts[1].trim().toUpperCase();
      if (x == 'M' || x == 'F') sex = x;
    }
    app.students.add(Student(id: app.newId(), name: name.toUpperCase(), sex: sex));
  }
  app.sortStudents();
  app.changed();
}

Future<void> showAddClassDialog(BuildContext context) async {
  final name = TextEditingController();
  final title = TextEditingController();
  var source = 'hp';

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        backgroundColor: kCard,
        surfaceTintColor: Colors.transparent,
        title: Text('Nouvelle classe', style: kHeadline.copyWith(fontSize: 22)),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: name,
                  decoration: inputDeco('Nom de la classe', hint: '3ème HP'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: title,
                  textCapitalization: TextCapitalization.characters,
                  decoration: inputDeco('Intitulé sur le bulletin',
                      hint: '3ème ANNEE HUMANITES PEDAGOGIE GENERALE'),
                ),
                const SizedBox(height: 16),
                Text('Cours de la classe',
                    style: kBody.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Container(
                  decoration: BoxDecoration(
                    color: kLow,
                    borderRadius: BorderRadius.circular(kRadius),
                    border: Border.all(color: kOutlineVar),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: source,
                      borderRadius: BorderRadius.circular(kRadius),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      items: [
                        const DropdownMenuItem(
                            value: 'hp', child: Text('Modèle HP (cours de ton Excel)')),
                        for (final c in app.classes)
                          DropdownMenuItem(
                            value: 'copy:${c.id}',
                            child: Text('Copier les cours de « ${c.info.className} »'),
                          ),
                        const DropdownMenuItem(
                            value: 'empty', child: Text('Aucun cours (je les ajouterai)')),
                      ],
                      onChanged: (v) => setS(() => source = v ?? source),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Les cours se modifient ensuite dans Réglages. L'export vers l'Excel de l'école ne reprend que les cours du modèle HP.",
                  style: kBody.copyWith(fontSize: 12, color: kInkVar),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Créer')),
        ],
      ),
    ),
  );

  final n = name.text.trim();
  if (ok != true || n.isEmpty) return;
  List<Course> courses;
  if (source == 'hp') {
    courses = defaultCourses();
  } else if (source == 'empty') {
    courses = [];
  } else {
    final id = source.substring(5);
    final src = app.classes.firstWhere((c) => c.id == id);
    courses = [
      for (final c in src.courses)
        Course(id: c.id, name: c.name, max: c.max, active: c.active),
    ];
  }
  app.addClass(
    name: n,
    title: title.text.trim().isEmpty ? n.toUpperCase() : title.text.trim(),
    courses: courses,
  );
}
