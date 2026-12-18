import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:xml/xml.dart';

import 'excel_export.dart' show kDataCols, kSheetOf;
import 'models.dart';
import 'widgets.dart';

class ImportResult {
  final ClassData data;
  final int students;
  final int marks;
  ImportResult(this.data, this.students, this.marks);
}

/// Lit un classeur construit sur le modèle de l'école (le même que celui rempli par l'export).
ImportResult parseSchoolWorkbook(Uint8List bytes, AppState app) {
  final archive = ZipDecoder().decodeBytes(bytes);
  String? textOf(String name) {
    final f = archive.findFile(name);
    if (f == null) return null;
    return utf8.decode(f.content as List<int>);
  }

  final wbXml = textOf('xl/workbook.xml');
  final relsXml = textOf('xl/_rels/workbook.xml.rels');
  if (wbXml == null || relsXml == null) {
    throw const FormatException("Ce fichier n'est pas un classeur Excel (.xlsx).");
  }
  final target = <String, String>{
    for (final r in XmlDocument.parse(relsXml).findAllElements('Relationship'))
      r.getAttribute('Id')!: r.getAttribute('Target')!,
  };
  final pathOf = <String, String>{};
  for (final s in XmlDocument.parse(wbXml).findAllElements('sheet')) {
    final t = target[s.getAttribute('r:id') ?? ''];
    if (t != null) {
      pathOf[s.getAttribute('name')!] = t.startsWith('/') ? t.substring(1) : 'xl/$t';
    }
  }
  if (!pathOf.containsKey('Info_Gen') || !pathOf.containsKey('Religion')) {
    throw const FormatException(
        "Ce classeur ne ressemble pas au modèle de bulletin de l'école (feuilles Info_Gen et Religion introuvables).");
  }

  // Chaînes partagées
  final shared = <String>[];
  final sstXml = textOf('xl/sharedStrings.xml');
  if (sstXml != null) {
    for (final si in XmlDocument.parse(sstXml).findAllElements('si')) {
      shared.add(si.findAllElements('t').map((t) => t.innerText).join());
    }
  }

  final cache = <String, Map<String, String>>{};
  Map<String, String> cells(String sheet) {
    return cache.putIfAbsent(sheet, () {
      final out = <String, String>{};
      final p = pathOf[sheet];
      final xml = p == null ? null : textOf(p);
      if (xml == null) return out;
      for (final c in XmlDocument.parse(xml).findAllElements('c')) {
        final ref = c.getAttribute('r');
        if (ref == null) continue;
        final t = c.getAttribute('t');
        String? v;
        if (t == 'inlineStr') {
          v = c.findAllElements('t').map((e) => e.innerText).join();
        } else {
          final ve = c.getElement('v');
          if (ve == null) continue;
          v = ve.innerText;
          if (t == 's') {
            final i = int.tryParse(v);
            v = (i != null && i >= 0 && i < shared.length) ? shared[i] : null;
          }
        }
        if (v != null && v.trim().isNotEmpty) out[ref] = v.trim();
      }
      return out;
    });
  }

  final ig = cells('Info_Gen');
  String info(String ref, String def) => ig[ref] ?? def;
  final d = ClassInfo();
  final classInfo = ClassInfo(
    province: info('D4', d.province),
    city: info('D6', d.city),
    commune: info('D8', d.commune),
    school: info('D10', d.school),
    code: info('D12', ''),
    year: info('D17', d.year),
    className: info('D21', 'Classe importée'),
    title: d.title,
    teacher: info('D19', ''),
  );

  String plain(String? v) {
    if (v == null) return '';
    final n = double.tryParse(v);
    if (n != null && n == n.roundToDouble()) return n.toInt().toString();
    return v;
  }

  String dateText(String? v) {
    if (v == null) return '';
    final n = double.tryParse(v);
    if (n != null && n > 10000 && n < 80000) {
      final dt = DateTime(1899, 12, 30).add(Duration(days: n.floor()));
      String two(int x) => x.toString().padLeft(2, '0');
      return '${two(dt.day)}/${two(dt.month)}/${dt.year}';
    }
    return v;
  }

  // Élèves : lignes 27 à 125 ; l'ordre des lignes se retrouve dans les fiches de cotes.
  final students = <Student>[];
  final rowOfStudent = <String, int>{};
  for (var k = 0; k < 99; k++) {
    final r = 27 + k;
    final name = ig['F$r'];
    if (name == null) continue;
    final s = Student(
      id: app.newId(),
      name: name.toUpperCase(),
      sex: (ig['G$r'] ?? '').toUpperCase(),
      birthPlace: ig['H$r'] ?? '',
      birthDate: dateText(ig['I$r']),
      permNo: plain(ig['J$r']),
    );
    students.add(s);
    rowOfStudent[s.id] = k;
  }

  // Cotes
  final courses = defaultCourses();
  final marks = <String, Map<String, List<double?>>>{};
  var count = 0;
  kSheetOf.forEach((cid, sheet) {
    final sc = cells(sheet);
    if (sc.isEmpty) return;
    for (final s in students) {
      final row = List<double?>.filled(6, null);
      var any = false;
      for (var i = 0; i < 6; i++) {
        final v = double.tryParse(sc['${kDataCols[i]}${13 + rowOfStudent[s.id]!}'] ?? '');
        if (v != null) {
          row[i] = v;
          any = true;
          count++;
        }
      }
      if (any) (marks[cid] ??= {})[s.id] = row;
    }
    // professeur titulaire du cours
    if (cid != kConduct && sc['I8'] != null) {
      for (final c in courses) {
        if (c.id == cid) c.teacher = sc['I8']!;
      }
    }
  });
  // « Micro Biologie » n'est comptée que si elle contient des cotes
  for (final c in courses) {
    if (c.id == 'micro_bio') c.active = (marks['micro_bio'] ?? {}).isNotEmpty;
  }

  var name = classInfo.className;
  if (app.classes.any((c) => c.info.className == name)) name = '$name (import)';
  classInfo.className = name;

  final data = ClassData(
    id: app.newId(),
    info: classInfo,
    courses: courses,
    students: students,
    marks: marks,
  );
  return ImportResult(data, students.length, count);
}

/// Choisir un classeur, l'analyser, demander confirmation puis créer une nouvelle classe.
Future<void> importExcelFlow(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final file = await openFile(acceptedTypeGroups: [
      const XTypeGroup(label: 'Classeur Excel', extensions: ['xlsx']),
    ]);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final res = parseSchoolWorkbook(bytes, app);
    if (res.students == 0) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Aucun élève trouvé dans la feuille Info_Gen de ce classeur.')));
      return;
    }
    if (!context.mounted) return;
    final ok = await confirmDialog(
      context,
      'Importer cette classe ?',
      '${res.students} élèves et ${res.marks} cotes seront ajoutés dans une nouvelle classe « ${res.data.info.className} ». Les autres classes ne sont pas modifiées.',
      ok: 'Importer',
    );
    if (ok) {
      app.addImportedClass(res.data);
      messenger.showSnackBar(SnackBar(
          content: Text('Classe « ${res.data.info.className} » importée.')));
    }
  } on FormatException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Import impossible : $e')));
  }
}
