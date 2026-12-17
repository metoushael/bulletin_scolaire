import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'models.dart';

pw.ThemeData _theme() => pw.ThemeData.withFont(
      base: pw.Font.times(),
      bold: pw.Font.timesBold(),
      italic: pw.Font.timesItalic(),
      boldItalic: pw.Font.timesBoldItalic(),
    );

/// Cellule simple du palmarès.
pw.Widget _cell(
  String t, {
  bool bold = false,
  double size = 8,
  pw.TextAlign align = pw.TextAlign.center,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 1.5),
    child: pw.Text(
      t,
      textAlign: align,
      style: pw.TextStyle(
        fontSize: size,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
//  Bulletin : mise en page calquée sur le classeur Excel de l'école
// ---------------------------------------------------------------------------

const double _pageW = 555;
const double _thick = 1.2;
const double _hair = 0.35;
// Largeurs des colonnes (en points) : Branches, 9 colonnes de cotes, bande grise, %, signature.
const List<double> _cw = [141, 33, 33, 31.5, 31.5, 33, 33, 31.5, 31.5, 34, 22.5, 24, 69.5];
const double _rowH = 14.5;

final PdfColor _greyBand = PdfColor.fromInt(0xFFBFBFBF);
final PdfColor _greyMax = PdfColor.fromInt(0xFFD9D9D9);

pw.Widget _g(
  double w,
  double h,
  String t, {
  bool bold = false,
  bool italic = false,
  double size = 9.5,
  PdfColor? color,
  PdfColor? fill,
  pw.Alignment align = pw.Alignment.center,
  bool border = true,
}) {
  pw.FontWeight weight = bold ? pw.FontWeight.bold : pw.FontWeight.normal;
  return pw.Container(
    width: w,
    height: h,
    alignment: align,
    padding: const pw.EdgeInsets.symmetric(horizontal: 2),
    decoration: pw.BoxDecoration(
      color: fill,
      border: border ? pw.Border.all(width: _hair) : null,
    ),
    child: pw.Text(
      t,
      style: pw.TextStyle(
        fontSize: size,
        fontWeight: weight,
        fontStyle: italic ? pw.FontStyle.italic : pw.FontStyle.normal,
        color: color,
      ),
    ),
  );
}

pw.Widget _vline(double h) => pw.Container(width: _thick, height: h, color: PdfColors.black);

/// Assemble une ligne du tableau : 13 cellules (A, B..J, K, L, M+N) avec les traits épais.
pw.Widget _tableRow(double h, List<pw.Widget> cells) {
  final out = <pw.Widget>[];
  for (var i = 0; i < cells.length; i++) {
    out.add(cells[i]);
    if (i == 0 || i == 4 || i == 8 || i == 9 || i == 10) out.add(_vline(h));
  }
  return pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: out);
}

pw.Widget _gap(double w, double h, {PdfColor? fill}) => pw.Container(
      width: w,
      height: h,
      decoration: pw.BoxDecoration(color: fill),
    );

pw.Widget _labelValue(String label, String value, {double size = 10}) {
  return pw.RichText(
    text: pw.TextSpan(
      text: label,
      style: pw.TextStyle(fontSize: size),
      children: [
        pw.TextSpan(
          text: value,
          style: pw.TextStyle(
            fontSize: size,
            fontWeight: pw.FontWeight.bold,
            fontStyle: pw.FontStyle.italic,
            decoration: pw.TextDecoration.underline,
          ),
        ),
      ],
    ),
  );
}

pw.Widget _boxes(String value, int n, double bw, double bh) {
  final chars = value.replaceAll(' ', '').split('');
  return pw.Row(
    mainAxisSize: pw.MainAxisSize.min,
    children: [
      for (var i = 0; i < n; i++)
        pw.Container(
          width: bw,
          height: bh,
          alignment: pw.Alignment.center,
          decoration: pw.BoxDecoration(border: pw.Border.all(width: _hair)),
          child: pw.Text(i < chars.length ? chars[i] : '',
              style: pw.TextStyle(fontSize: 9)),
        ),
    ],
  );
}

pw.Widget _section(pw.Widget child, {double? height}) => pw.Container(
      width: _pageW,
      height: height,
      decoration: pw.BoxDecoration(border: pw.Border.all(width: _thick)),
      child: child,
    );

pw.Widget _flag() {
  return pw.CustomPaint(
    size: PdfPoint(96, 58),
    painter: (PdfGraphics canvas, PdfPoint size) {
      final w = size.x;
      final h = size.y;
      canvas
        ..setFillColor(PdfColor.fromInt(0xFF66CCFF))
        ..drawRect(0, 0, w, h)
        ..fillPath();
      void band(double c, PdfColor color) {
        final slope = h / w;
        final x0 = c / slope;
        final x1 = (h - c) / slope;
        canvas
          ..setFillColor(color)
          ..moveTo(x0, 0)
          ..lineTo(w, h - c)
          ..lineTo(w, h)
          ..lineTo(x1, h)
          ..lineTo(0, c)
          ..lineTo(0, 0)
          ..closePath()
          ..fillPath();
      }

      band(h * 0.36, PdfColor.fromInt(0xFFFFE500));
      band(h * 0.27, PdfColor.fromInt(0xFFE8132B));
      // étoile jaune
      final cx = w * 0.17;
      final cy = h * 0.78;
      final rOut = h * 0.17;
      final rIn = rOut * 0.382;
      canvas.setFillColor(PdfColor.fromInt(0xFFFFE500));
      for (var i = 0; i < 10; i++) {
        final r = i.isEven ? rOut : rIn;
        final ang = math.pi / 2 + i * math.pi / 5;
        final x = cx + r * math.cos(ang);
        final y = cy + r * math.sin(ang);
        if (i == 0) {
          canvas.moveTo(x, y);
        } else {
          canvas.lineTo(x, y);
        }
      }
      canvas
        ..closePath()
        ..fillPath();
    },
  );
}

Future<Uint8List> buildBulletinsPdf(AppState a, List<Student> list) async {
  final doc = pw.Document(theme: _theme());
  if (list.isEmpty) {
    doc.addPage(pw.Page(build: (ctx) => pw.Text('Aucun élève.')));
    return doc.save();
  }
  final emblemBytes = (await rootBundle.load('assets/armoiries.png')).buffer.asUint8List();
  final emblem = pw.MemoryImage(emblemBytes);
  for (final s in list) {
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(20, 20, 20, 20),
        build: (ctx) => pw.FittedBox(
          fit: pw.BoxFit.scaleDown,
          alignment: pw.Alignment.topCenter,
          child: pw.SizedBox(width: _pageW, child: _bulletin(a, s, emblem)),
        ),
      ),
    );
  }
  return doc.save();
}

pw.Widget _bulletin(AppState a, Student s, pw.MemoryImage emblem) {
  final i = a.info;
  final dec = Calc.decision(a, s);

  // --- En-tête : drapeau, République, armoiries
  final header = _section(
    pw.Padding(
      padding: const pw.EdgeInsets.all(3),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.SizedBox(width: 100, height: 58, child: _flag()),
          pw.Expanded(
            child: pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Text('République Démocratique du Congo',
                    style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 3),
                pw.Text("MINISTERE DE L'ENSEIGNEMENT PRIMAIRE, SECONDAIRE",
                    style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 3),
                pw.Text('ET TECHNIQUE',
                    style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold)),
              ],
            ),
          ),
          pw.SizedBox(
            width: 100,
            height: 58,
            child: pw.Image(emblem, fit: pw.BoxFit.contain),
          ),
        ],
      ),
    ),
  );

  final idRow = _section(
    pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      child: pw.Row(
        children: [
          pw.Text('N° ID.', style: pw.TextStyle(fontSize: 10)),
          pw.SizedBox(width: 6),
          _boxes(s.idNo, 24, 20.5, 15),
        ],
      ),
    ),
  );

  final province = _section(
    pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: pw.Align(
        alignment: pw.Alignment.centerLeft,
        child: pw.Text('PROVINCE : ${i.province}', style: pw.TextStyle(fontSize: 10)),
      ),
    ),
  );

  final info = _section(
    pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(6, 4, 4, 4),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _labelValue('VILLE :  ', i.city),
                pw.SizedBox(height: 4),
                _labelValue('COMMUNE / TER. (1) :  ', i.commune),
                pw.SizedBox(height: 4),
                _labelValue('ECOLE :  ', i.school),
                pw.SizedBox(height: 4),
                pw.Row(children: [
                  pw.Text('CODE : ', style: pw.TextStyle(fontSize: 10)),
                  _boxes(i.code, 8, 14, 14),
                ]),
              ],
            ),
          ),
        ),
        pw.Container(width: _thick, height: 74, color: PdfColors.black),
        pw.Expanded(
          child: pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(6, 4, 4, 4),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _labelValue('ELEVE :  ', s.name),
                    _labelValue('SEXE : ', s.sex),
                  ],
                ),
                pw.SizedBox(height: 4),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _labelValue('NE(E) A :  ', s.birthPlace),
                    _labelValue(', LE  ', s.birthDate),
                  ],
                ),
                pw.SizedBox(height: 4),
                _labelValue('CLASSE :  ', i.className),
                pw.SizedBox(height: 4),
                pw.Row(children: [
                  pw.Text('N° PERM. ', style: pw.TextStyle(fontSize: 10)),
                  _boxes(s.permNo, 13, 14.5, 14),
                ]),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  final title = _section(
    pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Center(
        child: pw.Text(
          'BULLETIN DE LA ${i.title}',
          style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold),
        ),
      ),
    ),
  );

  // --- Tableau : en-têtes
  final w = _cw;
  pw.Widget semGroup(String t, double a1, double a2, double a3, double a4) {
    return pw.Column(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        _g(a1 + a2 + a3 + a4, 15, t, bold: true),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                _g(a1 + a2, 15, 'TRAV. JOURN.', bold: true, size: 8),
                pw.Row(children: [
                  _g(a1, 15, t == 'PREMIER SEMESTRE' ? '1ère P.' : '3ème P.', size: 8),
                  _g(a2, 15, t == 'PREMIER SEMESTRE' ? '2ème P.' : '4ème P.', size: 8),
                ]),
              ],
            ),
            _g(a3, 30, 'EXAM.', bold: true, size: 8),
            _g(a4, 30, 'TOTAL', bold: true, size: 8),
          ],
        ),
      ],
    );
  }

  final headerRow = pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      _g(w[0], 45, 'BRANCHES', bold: true, size: 10.5),
      _vline(45),
      semGroup('PREMIER SEMESTRE', w[1], w[2], w[3], w[4]),
      _vline(45),
      semGroup('SECOND SEMESTRE', w[5], w[6], w[7], w[8]),
      _vline(45),
      _g(w[9], 45, 'TOT. GEN.', bold: true, size: 8.5),
      _vline(45),
      _gap(w[10], 45, fill: _greyBand),
      _vline(45),
      pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          _g(w[11] + w[12], 15, 'EXAMEN DE', bold: true, size: 8),
          _g(w[11] + w[12], 15, 'REPECHAGE', bold: true, size: 8),
          pw.Row(children: [
            _g(w[11], 15, '%', bold: true, size: 8.5),
            _g(w[12], 15, 'Signat. Prof.', bold: true, size: 8),
          ]),
        ],
      ),
    ],
  );

  // --- Tableau : corps
  final groups = <int, List<Course>>{};
  for (final c in a.courses.where((c) => c.active)) {
    groups.putIfAbsent(c.max, () => []).add(c);
  }
  final keys = groups.keys.toList()..sort();

  final body = <pw.Widget>[];
  for (final m in keys) {
    body.add(_tableRow(_rowH, [
      _g(w[0], _rowH, 'MAXIMA', bold: true, align: pw.Alignment.centerLeft),
      for (var k = 0; k < 9; k++) _g(w[k + 1], _rowH, '${m * kMult[k]}', bold: true),
      _gap(w[10], _rowH, fill: _greyBand),
      _g(w[11], _rowH, '', fill: _greyMax),
      _g(w[12], _rowH, '', fill: _greyMax),
    ]));
    for (final c in groups[m]!) {
      final r = a.rowOf(c.id, s.id);
      body.add(_tableRow(_rowH, [
        _g(w[0], _rowH, c.name, align: pw.Alignment.centerLeft),
        for (var k = 0; k < 9; k++) _markCell(w[k + 1], c, r, k),
        _gap(w[10], _rowH, fill: _greyBand),
        _g(w[11], _rowH, ''),
        _g(w[12], _rowH, ''),
      ]));
    }
  }

  // --- Tableau : totaux
  final has = [for (var k = 0; k < 9; k++) Calc.hasData(a, s.id, k)];
  final tot = [for (var k = 0; k < 9; k++) Calc.total(a, s.id, k)];
  final mx = [for (var k = 0; k < 9; k++) Calc.maxGen(a, k)];
  final pc = [for (var k = 0; k < 9; k++) Calc.pct(tot[k], mx[k])];
  const periodCols = [0, 1, 4, 5];
  final conduct = a.rowOf(kConduct, s.id);
  const sumH = 16.0;

  pw.Widget label(String t) =>
      _g(w[0], sumH, t, bold: true, size: 10.5, align: pw.Alignment.centerLeft);
  pw.Widget grey() => _gap(w[10], sumH, fill: _greyBand);

  // Zone de droite (décision) : rendue en deux lignes fusionnées
  final rw = w[11] + w[12];
  pw.Widget decisionLine(String t, bool struck) => pw.Text(
        t,
        style: pw.TextStyle(
          fontSize: 6.5,
          decoration: struck ? pw.TextDecoration.lineThrough : null,
        ),
      );

  body.add(_tableRow(sumH, [
    label('MAXIMA GENER.'),
    for (var k = 0; k < 9; k++)
      _g(w[k + 1], sumH, fmt(mx[k]),
          bold: true, italic: true, size: 8.5, color: PdfColors.red),
    grey(),
    _g(rw, sumH, '', fill: _greyMax),
  ]));
  body.add(_tableRow(sumH, [
    label('TOTAUX'),
    for (var k = 0; k < 9; k++)
      _g(w[k + 1], sumH, has[k] ? fmt(tot[k]) : '', bold: true, size: 10.5),
    grey(),
    pw.Container(
      width: rw,
      height: sumH,
      padding: const pw.EdgeInsets.symmetric(horizontal: 3),
      alignment: pw.Alignment.centerLeft,
      decoration: pw.BoxDecoration(border: pw.Border.all(width: _hair)),
      child: pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          decisionLine('- Passe (1)', dec == 'double' || dec == 'echec'),
          decisionLine('- Double (1)', dec == 'passe' || dec == 'echec'),
        ],
      ),
    ),
  ]));
  body.add(_tableRow(sumH, [
    label('POURCENTAGE'),
    for (var k = 0; k < 9; k++)
      _g(w[k + 1], sumH, has[k] ? fmt(pc[k]) : '', bold: true, size: 10.5),
    grey(),
    pw.Container(
      width: rw,
      height: sumH,
      padding: const pw.EdgeInsets.symmetric(horizontal: 3),
      alignment: pw.Alignment.centerLeft,
      decoration: pw.BoxDecoration(border: pw.Border.all(width: _hair)),
      child: decisionLine('- A échoué (1)', dec == 'passe' || dec == 'double'),
    ),
  ]));
  body.add(_tableRow(sumH, [
    label("PLACE / NBRE D'ELEVES"),
    for (var k = 0; k < 9; k++)
      _g(w[k + 1], sumH, Calc.placeXl(a, s.id, k).trim() == '/' ? '' : Calc.placeXl(a, s.id, k),
          italic: true, size: 8.5),
    grey(),
    _g(rw, sumH, 'Le ....../....../20.....', size: 7),
  ]));
  body.add(_tableRow(sumH, [
    label('APPLICATION'),
    for (var k = 0; k < 9; k++)
      periodCols.contains(k)
          ? _g(w[k + 1], sumH, has[k] ? Calc.appr(pc[k]) : '', size: 10.5)
          : _g(w[k + 1], sumH, '', fill: _greyMax),
    grey(),
    _g(rw, sumH, "Le Chef d'Etablissement", size: 7),
  ]));
  body.add(_tableRow(sumH, [
    label('CONDUITE'),
    for (var k = 0; k < 9; k++)
      periodCols.contains(k)
          ? _g(w[k + 1], sumH, fmt(Calc.col(conduct, k)), italic: true, size: 9.5)
          : _g(w[k + 1], sumH, '', fill: _greyMax),
    grey(),
    _g(rw, sumH, "Sceau de l'école", size: 7),
  ]));
  body.add(pw.Row(children: [
    _g(w[0] + w[1] + w[2] + w[3] + w[4] + w[5] + w[6] + w[7] + w[8] + w[9] + 3 * _thick,
        22, 'Signature du Responsable',
        bold: true, size: 10, align: pw.Alignment.centerLeft),
    _vline(22),
    _gap(w[10], 22, fill: _greyBand),
    _vline(22),
    _g(rw, 22, ''),
  ]));

  final table = pw.Container(
    width: _pageW,
    decoration: pw.BoxDecoration(border: pw.Border.all(width: _thick)),
    child: pw.Column(
      mainAxisSize: pw.MainAxisSize.min,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [headerRow, ...body],
    ),
  );

  // --- Bas de page
  pw.Widget small(String t,
          {bool bold = false, bool italic = false, bool strike = false, double size = 9}) =>
      pw.Text(
        t,
        style: pw.TextStyle(
          fontSize: size,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          fontStyle: italic ? pw.FontStyle.italic : pw.FontStyle.normal,
          decoration: strike ? pw.TextDecoration.lineThrough : null,
        ),
      );

  final footer = _section(
    pw.Padding(
      padding: const pw.EdgeInsets.fromLTRB(6, 5, 6, 4),
      child: pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          small("- L'élève ne pourra passer dans la classe supérieure s'il n'a subi avec succès un examen de repêchage en ..........................................................."),
          pw.SizedBox(height: 3),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: small('................................................................................................................................................... (1)'),
          ),
          pw.SizedBox(height: 3),
          small("- L'élève passe dans la classe supérieure (1)", strike: dec == 'double' || dec == 'echec'),
          pw.SizedBox(height: 3),
          small("- L'élève double sa classe (1)", strike: dec == 'passe'),
          pw.SizedBox(height: 6),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: small('Fait à ......${i.city}......., Le ...../...../20.....'),
          ),
          pw.SizedBox(height: 6),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              small("Signature de l'élève", bold: true, size: 10),
              small("Sceau de l'école", bold: true, size: 10),
              small("Le Chef d'Etablissement", bold: true, size: 10),
            ],
          ),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: small('(Nom et signature)', bold: true, size: 8),
          ),
          pw.SizedBox(height: 2),
          small('(1) Biffer la mention inutile', size: 8),
          pw.RichText(
            text: pw.TextSpan(
              style: pw.TextStyle(fontSize: 8),
              children: [
                pw.TextSpan(
                    text: 'Note importante : ',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.TextSpan(text: "Le bulletin est sans valeur s'il est raturé ou surchargé"),
              ],
            ),
          ),
          pw.Center(
            child: small(
                'Interdiction formelle de reproduire ce bulletin sous peines des sanctions prévues par la loi',
                bold: true,
                italic: true,
                size: 8),
          ),
        ],
      ),
    ),
  );

  return pw.Column(
    mainAxisSize: pw.MainAxisSize.min,
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [header, idRow, province, info, title, table, footer],
  );
}

/// Cote d'un cours ; en rouge, gras et italique si elle est sous la moitié du maximum.
pw.Widget _markCell(double w, Course c, List<double?> r, int k) {
  final v = Calc.col(r, k);
  const inputCols = [0, 1, 2, 4, 5, 6];
  final low = v != null && inputCols.contains(k) && v < c.max * kMult[k] / 2;
  return _g(
    w,
    _rowH,
    fmt(v),
    bold: low,
    italic: low,
    color: low ? PdfColors.red : null,
  );
}

Future<Uint8List> buildPalmaresPdf(AppState a) async {
  final rows = Calc.palmares(a);
  final i = a.info;
  final doc = pw.Document(theme: _theme());
  final success = rows.where((r) => r.obs == 'Réussite').length;
  final fail = rows.where((r) => r.obs == 'Echec').length;

  pw.Widget head(String t) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 1),
        child: pw.Text(t, style: pw.TextStyle(fontSize: 10)),
      );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (ctx) => [
        pw.Center(
          child: pw.Text(i.school,
              style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
        ),
        pw.Center(child: head('${i.commune} / ${i.city}')),
        pw.SizedBox(height: 10),
        pw.Center(
          child: pw.Text(
            'FICHE DE PROCLAMATION - ANNEE SCOLAIRE ${i.year}',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              decoration: pw.TextDecoration.underline,
            ),
          ),
        ),
        pw.SizedBox(height: 10),
        head('PERIODE : Fin d\'année'),
        head('CLASSE : ${i.className}'),
        head('TITULAIRE : ${i.teacher}'),
        head('INSCRITS : ${a.students.length} élèves'),
        head('PARTICIPANTS : ${rows.length} élèves'),
        head('REUSSITES : $success élèves'),
        head('ECHECS : $fail élèves'),
        head('ABANDONS : ${a.students.length - rows.length} élèves'),
        pw.SizedBox(height: 10),
        pw.Table(
          border: pw.TableBorder.all(width: 0.5),
          columnWidths: <int, pw.TableColumnWidth>{
            0: pw.FlexColumnWidth(0.8),
            1: pw.FlexColumnWidth(4),
            2: pw.FlexColumnWidth(0.8),
            3: pw.FlexColumnWidth(1),
            4: pw.FlexColumnWidth(0.8),
            5: pw.FlexColumnWidth(1.2),
          },
          children: [
            pw.TableRow(
              decoration: pw.BoxDecoration(color: PdfColors.grey300),
              children: [
                _cell('PLACE', bold: true, size: 9),
                _cell('NOM ET POST-NOM', bold: true, size: 9),
                _cell('SEXE', bold: true, size: 9),
                _cell('%', bold: true, size: 9),
                _cell('APPL.', bold: true, size: 9),
                _cell('OBS.', bold: true, size: 9),
              ],
            ),
            for (final r in rows)
              pw.TableRow(children: [
                _cell('${r.place}', size: 9),
                _cell(r.student.name, size: 9, align: pw.TextAlign.left),
                _cell(r.student.sex, size: 9),
                _cell(fmt(r.pct), size: 9),
                _cell(r.appr, size: 9),
                _cell(r.obs, size: 9),
              ]),
          ],
        ),
      ],
    ),
  );
  return doc.save();
}
