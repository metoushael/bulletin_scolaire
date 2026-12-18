import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:xml/xml.dart';

import 'models.dart';

/// Correspondance cours de l'application -> feuille du classeur modèle de l'école.
const Map<String, String> kSheetOf = {
  'religion': 'Religion',
  'ev': 'Ev',
  'ecm': 'Ecm',
  'bio_mc': 'Bio_MicroChim',
  'dessin': 'Dessin',
  'gymna': 'Gymna',
  'eco_pol': 'Eco_Pol',
  'music': 'Music',
  'geo': 'Géo',
  'histoire': 'Histoire',
  'inform': 'Inform',
  'lang_nat': 'Lang_Nat',
  'micro_bio': 'Micro_Bio',
  'physique': 'Physique',
  'dida_disc': 'Dida_Disc',
  'dida_gen': 'Dida_Gen',
  'mathem': 'Mathem',
  'pedag': 'Pedag',
  'psycho': 'Psycho',
  'anglais': 'Anglais',
  'francais': 'Francais',
  kConduct: 'Conduite',
};

/// Colonnes de saisie des fiches de cotes : P1, P2, Ex1, P3, P4, Ex2.
const List<String> kDataCols = ['D', 'E', 'F', 'H', 'I', 'J'];

int _colNum(String c) {
  var n = 0;
  for (final u in c.codeUnits) {
    n = n * 26 + (u - 64);
  }
  return n;
}

String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

/// Une feuille du classeur, modifiée directement dans son XML pour conserver
/// intacts les styles, les formules, les images et la mise en page de l'école.
class _Sheet {
  final XmlDocument doc;
  late final XmlElement sheetData;
  final Map<int, XmlElement> rows = {};

  _Sheet(String xml) : doc = XmlDocument.parse(xml) {
    sheetData = doc.findAllElements('sheetData').first;
    for (final r in sheetData.findElements('row')) {
      rows[int.parse(r.getAttribute('r')!)] = r;
    }
  }

  XmlElement _row(int n) {
    final existing = rows[n];
    if (existing != null) return existing;
    final r = XmlElement(XmlName.fromString('row'),
        [XmlAttribute(XmlName.fromString('r'), '$n')]);
    final before = rows.keys.where((k) => k < n).toList();
    if (before.isEmpty) {
      sheetData.children.insert(0, r);
    } else {
      var best = before.first;
      for (final k in before) {
        if (k > best) best = k;
      }
      final idx = sheetData.children.indexOf(rows[best]!);
      sheetData.children.insert(idx + 1, r);
    }
    rows[n] = r;
    return r;
  }

  XmlElement _cell(String ref) {
    final m = RegExp(r'^([A-Z]+)(\d+)$').firstMatch(ref)!;
    final colName = m.group(1)!;
    final row = _row(int.parse(m.group(2)!));
    row.removeAttribute('spans');
    final cells = row.findElements('c').toList();
    for (final c in cells) {
      if (c.getAttribute('r') == ref) return c;
    }
    final fresh =
        XmlElement(XmlName.fromString('c'), [XmlAttribute(XmlName.fromString('r'), ref)]);
    for (final c in cells) {
      final cn = RegExp(r'^[A-Z]+').firstMatch(c.getAttribute('r')!)!.group(0)!;
      if (_colNum(cn) > _colNum(colName)) {
        row.children.insert(row.children.indexOf(c), fresh);
        return fresh;
      }
    }
    row.children.add(fresh);
    return fresh;
  }

  void _reset(XmlElement c) {
    c.children.clear();
    c.removeAttribute('t');
  }

  void setNum(String ref, double? v) {
    final c = _cell(ref);
    _reset(c);
    if (v == null) return;
    c.children.add(XmlElement(XmlName.fromString('v'), [], [XmlText(_num(v))]));
  }

  void setText(String ref, String? s) {
    final c = _cell(ref);
    _reset(c);
    if (s == null || s.isEmpty) return;
    c.setAttribute('t', 'inlineStr');
    c.children.add(XmlElement(XmlName.fromString('is'), [], [
      XmlElement(
        XmlName.fromString('t'),
        [XmlAttribute(XmlName.fromString('xml:space'), 'preserve')],
        [XmlText(s)],
      ),
    ]));
  }

  String serialize() => doc.toXmlString();
}

/// Remplit le classeur Excel de l'école (modèle fourni dans l'application) avec
/// les élèves et les cotes saisies. Les formules d'origine calculent ensuite
/// le bulletin dans Excel exactement comme d'habitude.
Future<Uint8List> buildFilledWorkbook(AppState a) async {
  final raw = await rootBundle.load('assets/modele_bulletin.xlsx');
  final archive = ZipDecoder().decodeBytes(raw.buffer.asUint8List());

  List<int> bytesOf(String name) {
    final f = archive.findFile(name);
    if (f == null) throw StateError('Fichier manquant dans le modèle : $name');
    return f.content as List<int>;
  }

  String textOf(String name) => utf8.decode(bytesOf(name));

  final wbDoc = XmlDocument.parse(textOf('xl/workbook.xml'));
  final relsDoc = XmlDocument.parse(textOf('xl/_rels/workbook.xml.rels'));
  final target = <String, String>{
    for (final r in relsDoc.findAllElements('Relationship'))
      r.getAttribute('Id')!: r.getAttribute('Target')!,
  };
  final pathOf = <String, String>{};
  for (final s in wbDoc.findAllElements('sheet')) {
    pathOf[s.getAttribute('name')!] = 'xl/${target[s.getAttribute('r:id')!]!}';
  }

  final sheets = <String, _Sheet>{};
  _Sheet sheet(String name) {
    final p = pathOf[name];
    if (p == null) throw StateError('Feuille absente du modèle : $name');
    return sheets.putIfAbsent(name, () => _Sheet(textOf(p)));
  }

  final info = a.info;
  final students = a.students;
  final teacherOf = {for (final c in a.courses) c.id: c.teacher};
  final maxStudents = 99;

  // 1) Informations générales + liste des élèves
  final ig = sheet('Info_Gen');
  ig.setText('D4', info.province);
  ig.setText('D6', info.city);
  ig.setText('D8', info.commune);
  ig.setText('D10', info.school);
  ig.setText('D12', info.code);
  ig.setText('D17', info.year);
  ig.setText('D19', info.teacher);
  ig.setText('D21', info.className);
  for (var i = 0; i < maxStudents; i++) {
    final r = 27 + i;
    final s = i < students.length ? students[i] : null;
    ig.setText('F$r', s?.name);
    ig.setText('G$r', s?.sex);
    ig.setText('H$r', s?.birthPlace);
    ig.setText('I$r', s?.birthDate);
    ig.setText('J$r', s?.permNo);
  }

  // 2) Fiches de cotes
  kSheetOf.forEach((cid, name) {
    final sh = sheet(name);
    if (cid != kConduct) sh.setText('I8', teacherOf[cid]);
    final byStudent = a.marks[cid] ?? const <String, List<double?>>{};
    for (var i = 0; i < maxStudents; i++) {
      final s = i < students.length ? students[i] : null;
      final row = s == null ? null : byStudent[s.id];
      for (var k = 0; k < 6; k++) {
        sh.setNum('${kDataCols[k]}${13 + i}', row?[k]);
      }
    }
  });

  // 3) Feuille Place : rang et nombre de participants pour chacune des 9 colonnes
  final pl = sheet('Place');
  const placeCols = ['D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L'];
  for (var k = 0; k < 9; k++) {
    final col = placeCols[k];
    final has = [for (final s in students) Calc.hasData(a, s.id, k)];
    final tot = [for (final s in students) Calc.total(a, s.id, k)];
    final part = has.where((h) => h).length;
    pl.setNum('${col}8', part == 0 ? null : part.toDouble());
    for (var n = 0; n < maxStudents; n++) {
      double? rank;
      if (n < students.length && has[n]) {
        var better = 0;
        for (var j = 0; j < students.length; j++) {
          if (has[j] && tot[j] > tot[n] + 1e-9) better++;
        }
        rank = (better + 1).toDouble();
      }
      pl.setNum('$col${13 + n}', rank);
    }
  }

  // 4) Bulletin : en-têtes des 4 bulletins de la page + premier élève
  final bl = sheet('Bulletin 2è HP');
  for (var k = 0; k < 4; k++) {
    final o = 61 * k;
    bl.setText('A${8 + o}', 'PROVINCE : ${info.province}');
    bl.setText('A${10 + o}', 'VILLE :  ${info.city}');
    bl.setText('A${11 + o}', 'COMMUNE / TER. (1) : …${info.commune}');
    bl.setText('A${12 + o}', 'ECOLE :   ${info.school}');
    bl.setText('A${14 + o}', 'CODE : ${info.code}');
    bl.setText('H${12 + o}', info.className);
    bl.setText('A${16 + o}', 'BULLETIN DE LA ${info.title}');
  }
  // Correction d'une erreur du modèle : la cote d'examen de Biologie/Micro Chimie
  // (2e semestre) testait la feuille Ecm au lieu de sa propre feuille.
  final fix = RegExp(r'Ecm!(\$A\$13:\$J\$111,\d+,FALSE\)="")');
  for (final f in bl.doc.findAllElements('f').toList()) {
    final t = f.innerText;
    if (t.contains('Bio_MicroChim') && fix.hasMatch(t)) {
      final nt = t.replaceAllMapped(fix, (m) => 'Bio_MicroChim!${m.group(1)}');
      f.children.clear();
      f.children.add(XmlText(nt));
    }
  }
  bl.setNum('P2', students.isEmpty ? null : 1);

  // 5) Forcer le recalcul : supprimer les valeurs en cache des formules
  for (final name in pathOf.keys) {
    final sh = sheet(name);
    for (final c in sh.doc.findAllElements('c').toList()) {
      if (c.getElement('f') != null) {
        for (final v in c.findElements('v').toList()) {
          c.children.remove(v);
        }
        c.removeAttribute('t');
      }
    }
  }
  final calc = wbDoc.findAllElements('calcPr').toList();
  if (calc.isNotEmpty) calc.first.setAttribute('fullCalcOnLoad', '1');

  // 6) Ré-empaqueter
  final replaced = <String, String>{
    'xl/workbook.xml': wbDoc.toXmlString(),
    for (final e in sheets.entries) pathOf[e.key]!: e.value.serialize(),
  };
  final out = Archive();
  for (final f in archive.files) {
    if (!f.isFile) continue;
    final custom = replaced[f.name];
    final data = custom != null ? utf8.encode(custom) : (f.content as List<int>);
    out.addFile(ArchiveFile(f.name, data.length, data));
  }
  final zipped = ZipEncoder().encode(out);
  return Uint8List.fromList(zipped!);
}
