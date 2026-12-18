import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Multiplicateur du maxima de periode pour chacune des 9 colonnes du bulletin :
/// 1ere P., 2eme P., Exam., Total S1, 3eme P., 4eme P., Exam., Total S2, Total general.
const List<int> kMult = [1, 1, 2, 4, 1, 1, 2, 4, 8];

/// Index de saisie (0..5 = P1, P2, Ex1, P3, P4, Ex2) pour chaque colonne ; -1 = colonne calculee.
const List<int> kDataIdx = [0, 1, 2, -1, 3, 4, 5, -1, -1];

const List<String> kColLabels = [
  '1ère P.',
  '2ème P.',
  'Exam.',
  'Total',
  '3ème P.',
  '4ème P.',
  'Exam.',
  'Total',
  'Tot. gén.',
];

const String kConduct = 'conduite';

String fmt(double? v, {int dec = 1}) {
  if (v == null) return '';
  var s = v.toStringAsFixed(dec);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '');
    s = s.replaceFirst(RegExp(r'\.$'), '');
  }
  return s.replaceAll('.', ',');
}

double? parseNum(String s) {
  final t = s.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  return double.tryParse(t);
}

class ClassInfo {
  String province;
  String city;
  String commune;
  String school;
  String code;
  String year;
  String className;
  String title;
  String teacher;

  ClassInfo({
    this.province = 'SUD-KIVU',
    this.city = 'BUKAVU',
    this.commune = 'IBANDA',
    this.school = 'INSTITUT AMANI',
    this.code = '',
    this.year = '2026 - 2027',
    this.className = '2ème HP',
    this.title = '2ème ANNEE HUMANITES PEDAGOGIE GENERALE',
    this.teacher = '',
  });

  Map<String, dynamic> toJson() => {
        'province': province,
        'city': city,
        'commune': commune,
        'school': school,
        'code': code,
        'year': year,
        'className': className,
        'title': title,
        'teacher': teacher,
      };

  factory ClassInfo.fromJson(Map<String, dynamic> j) {
    final d = ClassInfo();
    String g(String k, String def) => (j[k] ?? def).toString();
    return ClassInfo(
      province: g('province', d.province),
      city: g('city', d.city),
      commune: g('commune', d.commune),
      school: g('school', d.school),
      code: g('code', d.code),
      year: g('year', d.year),
      className: g('className', d.className),
      title: g('title', d.title),
      teacher: g('teacher', d.teacher),
    );
  }
}

class Student {
  final String id;
  String name;
  String sex;
  String birthPlace;
  String birthDate;
  String permNo;
  String idNo;

  /// 'auto', 'passe', 'double' ou 'echec'
  String decision;

  Student({
    required this.id,
    required this.name,
    this.sex = '',
    this.birthPlace = '',
    this.birthDate = '',
    this.permNo = '',
    this.idNo = '',
    this.decision = 'auto',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'sex': sex,
        'birthPlace': birthPlace,
        'birthDate': birthDate,
        'permNo': permNo,
        'idNo': idNo,
        'decision': decision,
      };

  factory Student.fromJson(Map<String, dynamic> j) {
    String g(String k, String def) => (j[k] ?? def).toString();
    return Student(
      id: g('id', ''),
      name: g('name', ''),
      sex: g('sex', ''),
      birthPlace: g('birthPlace', ''),
      birthDate: g('birthDate', ''),
      permNo: g('permNo', ''),
      idNo: g('idNo', ''),
      decision: g('decision', 'auto'),
    );
  }
}

class Course {
  final String id;
  String name;

  /// Maxima d'une periode (10, 20, 40, 50...). L'examen vaut le double.
  int max;
  bool active;
  String teacher;

  Course({
    required this.id,
    required this.name,
    required this.max,
    this.active = true,
    this.teacher = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'max': max,
        'active': active,
        'teacher': teacher,
      };

  factory Course.fromJson(Map<String, dynamic> j) => Course(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        max: ((j['max'] as num?) ?? 10).toInt(),
        active: (j['active'] as bool?) ?? true,
        teacher: (j['teacher'] ?? '').toString(),
      );
}

List<Course> defaultCourses() => [
      Course(id: 'religion', name: 'Religion', max: 10),
      Course(id: 'ev', name: 'Education à la vie', max: 10),
      Course(id: 'ecm', name: 'Ed. Civ. & Morale', max: 10),
      Course(id: 'bio_mc', name: 'Biologie / Micro Chimie', max: 20),
      Course(id: 'dessin', name: 'Dessin', max: 20),
      Course(id: 'gymna', name: 'Education physique', max: 20),
      Course(id: 'eco_pol', name: 'Economie politique', max: 20),
      Course(id: 'music', name: 'Education musicale / Théâtrale', max: 20),
      Course(id: 'geo', name: 'Géographie', max: 20),
      Course(id: 'histoire', name: 'Histoire', max: 20),
      Course(id: 'inform', name: 'Informatique', max: 20),
      Course(id: 'lang_nat', name: 'Langues nationales', max: 20),
      Course(id: 'micro_bio', name: 'Micro Biologie', max: 20, active: false),
      Course(id: 'physique', name: 'Physique', max: 20),
      Course(id: 'dida_disc', name: 'Didactique des disciplines', max: 40),
      Course(id: 'dida_gen', name: 'Didactique générale', max: 40),
      Course(id: 'mathem', name: 'Mathématiques', max: 40),
      Course(id: 'pedag', name: 'Pédagogie', max: 40),
      Course(id: 'psycho', name: 'Psychologie', max: 40),
      Course(id: 'anglais', name: 'Anglais', max: 50),
      Course(id: 'francais', name: 'Français', max: 50),
    ];

/// Une classe : ses informations, ses cours, ses élèves et leurs cotes.
class ClassData {
  final String id;
  ClassInfo info;
  List<Course> courses;
  List<Student> students;

  /// courseId -> studentId -> [P1, P2, Ex1, P3, P4, Ex2]
  Map<String, Map<String, List<double?>>> marks;
  String selectedCourse;

  ClassData({
    required this.id,
    ClassInfo? info,
    List<Course>? courses,
    List<Student>? students,
    Map<String, Map<String, List<double?>>>? marks,
    this.selectedCourse = 'religion',
  })  : info = info ?? ClassInfo(),
        courses = courses ?? defaultCourses(),
        students = students ?? [],
        marks = marks ?? {};

  Map<String, dynamic> toJson() => {
        'id': id,
        'info': info.toJson(),
        'courses': courses.map((c) => c.toJson()).toList(),
        'students': students.map((s) => s.toJson()).toList(),
        'marks': marks,
        'selectedCourse': selectedCourse,
      };

  factory ClassData.fromJson(Map<String, dynamic> j, {String? fallbackId}) {
    final info = ClassInfo.fromJson(
        (j['info'] ?? <String, dynamic>{}) as Map<String, dynamic>);
    final rawCourses = (j['courses'] ?? []) as List;
    final courses =
        rawCourses.map((e) => Course.fromJson(e as Map<String, dynamic>)).toList();
    final students = ((j['students'] ?? []) as List)
        .map((e) => Student.fromJson(e as Map<String, dynamic>))
        .toList();
    final marks = <String, Map<String, List<double?>>>{};
    final raw = (j['marks'] ?? <String, dynamic>{}) as Map<String, dynamic>;
    raw.forEach((cid, v) {
      final byStudent = <String, List<double?>>{};
      (v as Map<String, dynamic>).forEach((sid, arr) {
        final list = (arr as List)
            .map<double?>((x) => x == null ? null : (x as num).toDouble())
            .toList();
        while (list.length < 6) {
          list.add(null);
        }
        byStudent[sid] = list;
      });
      marks[cid] = byStudent;
    });
    return ClassData(
      id: (j['id'] ?? fallbackId ?? 'c1').toString(),
      info: info,
      // une liste de cours vide est volontaire (section sans cours pour l'instant)
      courses: j.containsKey('courses') ? courses : defaultCourses(),
      students: students,
      marks: marks,
      selectedCourse: (j['selectedCourse'] ?? 'religion').toString(),
    );
  }
}

/// Onglet affiché (0 Classe, 1 Cotes, 2 Bulletins, 3 Palmarès, 4 Réglages).
final ValueNotifier<int> navIndex = ValueNotifier<int>(0);

class AppState extends ChangeNotifier {
  static const String _key = 'bulletin_data_v1';

  List<ClassData> classes = [ClassData(id: 'c1')];
  String activeId = 'c1';

  /// Incremente a chaque changement de classe ou restauration pour reinitialiser les champs de saisie.
  int revision = 0;

  Timer? _timer;
  int _counter = 0;

  ClassData get current =>
      classes.firstWhere((c) => c.id == activeId, orElse: () => classes.first);

  // La classe active se comporte comme avant : app.info, app.students, app.marks...
  ClassInfo get info => current.info;
  set info(ClassInfo v) => current.info = v;
  List<Course> get courses => current.courses;
  set courses(List<Course> v) => current.courses = v;
  List<Student> get students => current.students;
  set students(List<Student> v) => current.students = v;
  Map<String, Map<String, List<double?>>> get marks => current.marks;
  set marks(Map<String, Map<String, List<double?>>> v) => current.marks = v;
  String get selectedCourse => current.selectedCourse;
  set selectedCourse(String v) => current.selectedCourse = v;

  String newId() => '${DateTime.now().microsecondsSinceEpoch}_${_counter++}';

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getString(_key);
      if (s != null) await importJson(s);
    } catch (e) {
      debugPrint('Chargement impossible : $e');
    }
  }

  Future<void> _persist() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, await exportJson());
    } catch (e) {
      debugPrint('Enregistrement impossible : $e');
    }
  }

  /// Les informations de l'école sont communes à toutes les classes.
  void _syncShared() {
    final src = info;
    for (final c in classes) {
      if (identical(c, current)) continue;
      c.info.province = src.province;
      c.info.city = src.city;
      c.info.commune = src.commune;
      c.info.school = src.school;
      c.info.code = src.code;
      c.info.year = src.year;
    }
  }

  /// A appeler apres toute modification : notifie l'interface et enregistre.
  void changed() {
    _syncShared();
    notifyListeners();
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 500), _persist);
  }

  Future<String> exportJson() async => jsonEncode({
        'version': 2,
        'activeId': activeId,
        'classes': classes.map((c) => c.toJson()).toList(),
      });

  /// Lit une sauvegarde (ancien format à une classe ou nouveau format à plusieurs classes).
  Future<void> importJson(String text) async {
    final j = jsonDecode(text) as Map<String, dynamic>;
    List<ClassData> list;
    var active = 'c1';
    if (j['classes'] is List) {
      list = (j['classes'] as List)
          .map((e) => ClassData.fromJson(e as Map<String, dynamic>))
          .toList();
      active = (j['activeId'] ?? '').toString();
    } else {
      list = [ClassData.fromJson(j, fallbackId: 'c1')];
    }
    if (list.isEmpty) list = [ClassData(id: 'c1')];
    classes = list;
    activeId = classes.any((c) => c.id == active) ? active : classes.first.id;
    revision++;
    notifyListeners();
  }

  List<double?> rowOf(String courseId, String studentId) {
    return marks[courseId]?[studentId] ?? List<double?>.filled(6, null);
  }

  void setMark(String courseId, String studentId, int idx, double? v) {
    final byStudent = marks.putIfAbsent(courseId, () => {});
    final row =
        byStudent.putIfAbsent(studentId, () => List<double?>.filled(6, null));
    row[idx] = v;
    changed();
  }

  void sortStudents() {
    students
        .sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  void addStudent(Student s) {
    students.add(s);
    sortStudents();
    changed();
  }

  void removeStudent(Student s) {
    students.removeWhere((x) => x.id == s.id);
    for (final m in marks.values) {
      m.remove(s.id);
    }
    changed();
  }

  void addCourse(String name, int max) {
    courses.add(Course(id: newId(), name: name, max: max));
    changed();
  }

  void removeCourse(Course c) {
    courses.removeWhere((x) => x.id == c.id);
    marks.remove(c.id);
    changed();
  }

  void clearMarks() {
    marks = {};
    revision++;
    changed();
  }

  // --- Plusieurs classes -------------------------------------------------

  void switchClass(String id) {
    if (!classes.any((c) => c.id == id)) return;
    activeId = id;
    revision++;
    notifyListeners();
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 500), _persist);
  }

  /// Crée une classe vide (ou avec les cours donnés) et la rend active.
  void addClass({
    required String name,
    required String title,
    required List<Course> courses,
  }) {
    final base = info;
    final c = ClassData(
      id: newId(),
      info: ClassInfo(
        province: base.province,
        city: base.city,
        commune: base.commune,
        school: base.school,
        code: base.code,
        year: base.year,
        className: name,
        title: title,
        teacher: '',
      ),
      courses: courses,
    );
    classes.add(c);
    activeId = c.id;
    revision++;
    changed();
  }

  /// Ajoute une classe venant d'un import et la rend active.
  void addImportedClass(ClassData c) {
    classes.add(c);
    activeId = c.id;
    revision++;
    changed();
  }

  void deleteCurrentClass() {
    if (classes.length < 2) return;
    final id = activeId;
    classes.removeWhere((c) => c.id == id);
    activeId = classes.first.id;
    revision++;
    changed();
  }
}

final AppState app = AppState();

class PalmaresRow {
  final Student student;
  final double pct;
  final int place;
  final String appr;
  final String obs;
  PalmaresRow(this.student, this.pct, this.place, this.appr, this.obs);
}

/// Toutes les regles de calcul du bulletin (reprises du classeur Excel).
class Calc {
  /// Valeur d'une colonne (0..8) pour une ligne de cotes.
  static double? col(List<double?> r, int i) {
    switch (i) {
      case 0:
        return r[0];
      case 1:
        return r[1];
      case 2:
        return r[2];
      case 3:
        if (r[0] == null || r[1] == null || r[2] == null) return null;
        return r[0]! + r[1]! + r[2]!;
      case 4:
        return r[3];
      case 5:
        return r[4];
      case 6:
        return r[5];
      case 7:
        if (r[3] == null || r[4] == null || r[5] == null) return null;
        return r[3]! + r[4]! + r[5]!;
      default:
        final a = col(r, 3);
        final b = col(r, 7);
        if (a == null || b == null) return null;
        return a + b;
    }
  }

  static Iterable<Course> activeCourses(AppState a) =>
      a.courses.where((c) => c.active);

  static double total(AppState a, String sid, int i) {
    var s = 0.0;
    for (final c in activeCourses(a)) {
      final v = col(a.rowOf(c.id, sid), i);
      if (v != null) s += v;
    }
    return s;
  }

  static bool hasData(AppState a, String sid, int i) {
    for (final c in activeCourses(a)) {
      if (col(a.rowOf(c.id, sid), i) != null) return true;
    }
    return false;
  }

  static double maxGen(AppState a, int i) {
    var s = 0.0;
    for (final c in activeCourses(a)) {
      s += c.max * kMult[i];
    }
    return s;
  }

  /// Pourcentage tronque a une decimale (ROUNDDOWN d'Excel).
  static double pct(double tot, double max) {
    if (max <= 0) return 0;
    return (tot * 100 / max * 10 + 1e-9).floorToDouble() / 10;
  }

  static String place(AppState a, String sid, int i) {
    if (!hasData(a, sid, i)) return '/';
    final mine = total(a, sid, i);
    var better = 0;
    var part = 0;
    for (final s in a.students) {
      if (!hasData(a, s.id, i)) continue;
      part++;
      if (total(a, s.id, i) > mine + 1e-9) better++;
    }
    return '${better + 1}/$part';
  }

  /// Place au format du bulletin Excel de l'école : « 4e /6 ».
  static String placeXl(AppState a, String sid, int i) {
    final p = place(a, sid, i);
    if (p == '/') return '  /';
    final parts = p.split('/');
    return '${parts[0]}e /${parts[1]}';
  }

  static String appr(double p) {
    if (p <= 0) return '';
    if (p < 50) return 'M';
    if (p < 55) return 'AB';
    if (p < 70) return 'B';
    if (p < 80) return 'TB';
    return 'E';
  }

  static double annualPct(AppState a, String sid) =>
      pct(total(a, sid, 8), maxGen(a, 8));

  /// 'passe', 'double', 'echec' ou '' (pas encore de donnees).
  static String decision(AppState a, Student s) {
    if (s.decision == 'passe' || s.decision == 'double' || s.decision == 'echec') {
      return s.decision;
    }
    if (!hasData(a, s.id, 8)) return '';
    return annualPct(a, s.id) >= 50 ? 'passe' : 'double';
  }

  static List<PalmaresRow> palmares(AppState a) {
    final data = a.students.where((s) => hasData(a, s.id, 8)).toList();
    final tot = {for (final s in data) s.id: total(a, s.id, 8)};
    data.sort((x, y) => tot[y.id]!.compareTo(tot[x.id]!));
    final out = <PalmaresRow>[];
    for (var n = 0; n < data.length; n++) {
      final s = data[n];
      var place = n + 1;
      if (n > 0 && (tot[s.id]! - tot[data[n - 1].id]!).abs() < 1e-9) {
        place = out.last.place;
      }
      final p = annualPct(a, s.id);
      final d = decision(a, s);
      out.add(PalmaresRow(
        s,
        p,
        place,
        appr(p),
        d == 'passe' ? 'Réussite' : (d == 'double' || d == 'echec' ? 'Echec' : ''),
      ));
    }
    return out;
  }
}

const List<String> kDataLabels = [
  '1ère P.',
  '2ème P.',
  'Exam. S1',
  '3ème P.',
  '4ème P.',
  'Exam. S2',
];

class Completion {
  final int filled;
  final int total;
  const Completion(this.filled, this.total);
  int get missing => total - filled;
  double get ratio => total == 0 ? 1 : filled / total;
  int get percent => (ratio * 100).floor();
}

/// Suivi de saisie : cotes attendues, saisies et manquantes.
class Check {
  /// Colonnes de saisie attendues pour un cours (la conduite n'a pas d'examen).
  static List<int> columns(String courseId) =>
      courseId == kConduct ? const [0, 1, 3, 4] : const [0, 1, 2, 3, 4, 5];

  static Completion course(AppState a, String courseId) {
    final cols = columns(courseId);
    var filled = 0;
    for (final s in a.students) {
      final r = a.rowOf(courseId, s.id);
      for (final k in cols) {
        if (r[k] != null) filled++;
      }
    }
    return Completion(filled, a.students.length * cols.length);
  }

  /// Libellés des cotes manquantes d'un élève pour un cours.
  static List<String> missingLabels(AppState a, String courseId, Student s) {
    final r = a.rowOf(courseId, s.id);
    return [
      for (final k in columns(courseId))
        if (r[k] == null) kDataLabels[k],
    ];
  }

  /// Identifiants des cours à contrôler : cours actifs + conduite.
  static List<String> courseIds(AppState a) =>
      [...a.courses.where((c) => c.active).map((c) => c.id), kConduct];

  static Completion overall(AppState a) {
    var filled = 0;
    var total = 0;
    for (final id in courseIds(a)) {
      final c = course(a, id);
      filled += c.filled;
      total += c.total;
    }
    return Completion(filled, total);
  }

  static int missingForStudent(AppState a, Student s) {
    var n = 0;
    for (final id in courseIds(a)) {
      n += missingLabels(a, id, s).length;
    }
    return n;
  }

  static String courseName(AppState a, String id) {
    if (id == kConduct) return 'Conduite';
    for (final c in a.courses) {
      if (c.id == id) return c.name;
    }
    return id;
  }
}
