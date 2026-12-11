import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'curriculum.dart';
import 'gemini_client.dart';
import 'google_backup.dart';

const mint = Color(0xff70E6B9);
const surface = Color(0xff172427);
const bg = Color(0xff0C1518);
const version = '1.0.0';

void main() => runApp(const SzkolaApp());

class SzkolaApp extends StatelessWidget {
  const SzkolaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CCTVG Szkoła AI',
      theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(seedColor: mint, brightness: Brightness.dark, surface: surface),
          scaffoldBackgroundColor: bg,
          inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: surface,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
          cardTheme: const CardThemeData(color: surface, elevation: 0),
          navigationBarTheme: const NavigationBarThemeData(backgroundColor: surface, indicatorColor: Color(0xff285747))),
      home: const Home());
}

class Entry {
  final String id, mode, subject, question, answer, date, thread;
  final List<String> photos, sources;
  Entry(this.id, this.mode, this.subject, this.question, this.answer, this.date, this.photos, this.sources, this.thread);
  Map<String, dynamic> toJson() => {
        'id': id, 'mode': mode, 'subject': subject, 'question': question, 'answer': answer,
        'date': date, 'photos': photos, 'sources': sources, 'thread': thread
      };
  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
      j['id'].toString(),
      (j['mode'] ?? 'chat').toString(),
      (j['subject'] ?? 'chemia').toString(),
      (j['question'] ?? '').toString(),
      (j['answer'] ?? '').toString(),
      (j['date'] ?? DateTime.now().toIso8601String()).toString(),
      List<String>.from(j['photos'] ?? []),
      List<String>.from(j['sources'] ?? []),
      (j['thread'] ?? j['id']).toString());
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final cloud = GoogleBackup();
  int tab = 0;
  bool busy = false, loading = true, web = false;
  String mode = 'solve', endpoint = '', token = '', model = GeminiClient.defaultModel, error = '';
  String school = 'Technikum', scope = 'Podstawowy', style = 'Standard', subjectId = 'matematyka', libFilter = '';
  int grade = 1;
  String thread = '';
  final question = TextEditingController(), search = TextEditingController();
  final scroll = ScrollController();
  final picker = ImagePicker(), tts = FlutterTts();
  final storage = const FlutterSecureStorage();
  List<XFile> images = [];
  List<Entry> memory = [];
  Entry? selectedBook;
  Directory? root;

  Subject get subject => subjectById(subjectId);
  String get levelLabel => '$school • kl. $grade • ${scope.toLowerCase()}';
  List<Entry> get threadEntries {
    if (thread.isEmpty) return [];
    final list = memory.where((e) => e.thread == thread).toList()..sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  @override
  void initState() {
    super.initState();
    init();
  }

  Future<void> init() async {
    try {
      root = await getApplicationDocumentsDirectory();
      final prefs = await SharedPreferences.getInstance();
      endpoint = prefs.getString('endpoint') ?? '';
      model = prefs.getString('model') ?? GeminiClient.defaultModel;
      school = prefs.getString('school') ?? 'Technikum';
      if (!schools.containsKey(school)) school = 'Technikum';
      grade = (prefs.getInt('grade') ?? 1).clamp(1, schools[school]!).toInt();
      scope = prefs.getString('scope') ?? 'Podstawowy';
      if (!scopes.contains(scope)) scope = 'Podstawowy';
      style = prefs.getString('style') ?? 'Standard';
      if (!styles.contains(style)) style = 'Standard';
      subjectId = subjectById(prefs.getString('subject') ?? 'matematyka').id;
      web = prefs.getBool('web') ?? false;
      token = await storage.read(key: 'token') ?? '';
      final f = File('${root!.path}/memory.json');
      if (await f.exists()) {
        memory = (jsonDecode(await f.readAsString()) as List).map((e) => Entry.fromJson(Map<String, dynamic>.from(e))).toList();
      }
      final lost = await picker.retrieveLostData();
      if (!lost.isEmpty && lost.files != null) {
        images = lost.files!.take(5).toList();
        tab = 1;
      }
    } catch (e) {
      error = 'Nie udało się odczytać danych: $e';
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> persist() async {
    final f = File('${root!.path}/memory.json');
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(memory.map((e) => e.toJson()).toList()), flush: true);
    await tmp.rename(f.path);
  }

  Future<void> saveSubject(String id) async {
    setState(() {
      if (id != subjectId) thread = '';
      subjectId = id;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('subject', id);
  }

  void notify(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }

  void go(int n) => setState(() => tab = n);

  void scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    });
  }

  Future<void> addPhoto(bool camera) async {
    try {
      final room = 5 - images.length;
      if (room <= 0) {
        notify('Maksymalnie 5 zdjęć na analizę.');
        return;
      }
      List<XFile> picked = [];
      if (camera) {
        final f = await picker.pickImage(source: ImageSource.camera, maxWidth: 2000, imageQuality: 85);
        if (f != null) picked.add(f);
      } else {
        picked = await picker.pickMultiImage(maxWidth: 2000, imageQuality: 85);
      }
      if (mounted) setState(() => images.addAll(picked.take(room)));
    } catch (e) {
      notify('Nie udało się otworzyć aparatu lub galerii: $e');
    }
  }

  Set<String> words(String s) => s.toLowerCase().split(RegExp(r'[^a-ząćęłńóśźż0-9]+')).where((w) => w.length > 3).toSet();

  /// Materiały pomocnicze z pamięci: wybrany podręcznik + najbardziej podobne wpisy z tego przedmiotu.
  String contextFor(String q) {
    final query = words(q);
    final inThread = threadEntries.map((e) => e.id).toSet();
    final scored = memory
        .where((e) => e.subject == subjectId && !inThread.contains(e.id))
        .map((e) => MapEntry(e, words(e.question + ' ' + e.answer).intersection(query).length))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final entries = <Entry>[];
    if (selectedBook != null && !inThread.contains(selectedBook!.id)) entries.add(selectedBook!);
    for (final x in scored) {
      if (entries.length >= 4) break;
      if (x.value > 1 && !entries.contains(x.key)) entries.add(x.key);
    }
    final s = entries.map((e) => 'Materiał ${e.date.substring(0, 10)}: ${e.question}\n${e.answer}').join('\n---\n');
    return s.length > 14000 ? s.substring(0, 14000) : s;
  }

  /// Ostatnie wymiany w bieżącej rozmowie, żeby AI pamiętało kontekst.
  String historyText() {
    final list = threadEntries;
    final last = list.length > 6 ? list.sublist(list.length - 6) : list;
    final buf = StringBuffer();
    for (final e in last) {
      final a = e.answer.length > 3500 ? e.answer.substring(0, 3500) + ' […]' : e.answer;
      buf.writeln('UCZEŃ (${modes[e.mode] ?? e.mode}): ${e.question}');
      buf.writeln('KOREPETYTOR: $a');
      buf.writeln('---');
    }
    return buf.toString().trim();
  }

  String? mimeOf(List<int> b) {
    if (b.length > 3 && b[0] == 0xFF && b[1] == 0xD8) return 'image/jpeg';
    if (b.length > 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return 'image/png';
    if (b.length > 12 && b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46 && b[8] == 0x57 && b[9] == 0x45) return 'image/webp';
    return null;
  }

  Future<void> runAI({String? forcedMode, String? text}) async {
    if (busy) return;
    if (text != null) question.text = text;
    final selectedMode = forcedMode ?? mode;
    if (token.isEmpty) {
      notify('W ustawieniach wpisz własny klucz Gemini lub dane swojego serwera.');
      go(4);
      return;
    }
    if (images.isEmpty && question.text.trim().isEmpty) {
      notify('Dodaj zdjęcie lub wpisz pytanie.');
      return;
    }
    if ((selectedMode == 'cover' || selectedMode == 'contents') && images.isEmpty) {
      notify('Dodaj zdjęcie okładki lub spisu treści.');
      return;
    }
    final uri = Uri.tryParse(endpoint.replaceAll(RegExp(r'/+$'), '') + '/tutor');
    if (endpoint.isNotEmpty && (uri == null || uri.scheme != 'https' || uri.host.isEmpty)) {
      notify('Wymagany poprawny adres HTTPS.');
      return;
    }
    final q = question.text.trim(), batch = List<XFile>.of(images), subj = subject;
    final level = GeminiClient.levelText(school, grade, scope, style);
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final encoded = <Map<String, String>>[];
      final raw = <List<int>>[];
      int total = 0;
      for (final photo in batch) {
        final bytes = await photo.readAsBytes();
        if (bytes.length > 6000000) throw Exception('Zdjęcie za duże; wybierz mniejsze.');
        final mime = mimeOf(bytes);
        if (mime == null) throw Exception('Nieobsługiwany format zdjęcia. Użyj JPG lub PNG.');
        final b64 = base64Encode(bytes);
        total += b64.length;
        if (total > 18000000) throw Exception('Zdjęcia za duże łącznie. Podziel na mniejsze partie.');
        encoded.add({'mime': mime, 'data': b64});
        raw.add(bytes);
      }
      final history = historyText(), memo = contextFor(q);
      final Map data;
      if (endpoint.isEmpty) {
        data = await GeminiClient(model: model).tutor(
            key: token, mode: selectedMode, question: q, context: memo, history: history,
            subject: subj, level: level, images: encoded, web: web);
      } else {
        final response = await http
            .post(uri!,
                headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
                body: jsonEncode({
                  'mode': selectedMode, 'question': q, 'context': memo, 'history': history,
                  'subject': subj.id, 'subjectName': subj.name, 'school': school, 'grade': grade, 'scope': scope,
                  'style': style, 'level': level, 'web': web,
                  'images': encoded.map((e) => e['data']).toList(), 'mimeTypes': encoded.map((e) => e['mime']).toList()
                }))
            .timeout(const Duration(seconds: 220));
        if (response.statusCode != 200) throw Exception('Błąd serwera ' + response.statusCode.toString() + '. Sprawdź ustawienia i dostępność API.');
        data = jsonDecode(utf8.decode(response.bodyBytes)) as Map;
      }
      final answer = (data['answer'] ?? '').toString();
      if (answer.trim().isEmpty) throw Exception('Pusta odpowiedź AI.');
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      final saved = <String>[];
      for (var i = 0; i < raw.length; i++) {
        final ext = encoded[i]['mime'] == 'image/png' ? 'png' : (encoded[i]['mime'] == 'image/webp' ? 'webp' : 'jpg');
        final f = File('${root!.path}/${id}_$i.$ext');
        await f.writeAsBytes(raw[i]);
        saved.add(f.path);
      }
      final th = thread.isEmpty ? id : thread;
      final entry = Entry(id, selectedMode, subj.id, q.isEmpty ? (modes[selectedMode] ?? 'Pytanie') : q, answer,
          DateTime.now().toIso8601String(), saved, List<String>.from(data['sources'] ?? []), th);
      memory.insert(0, entry);
      await persist();
      if (mounted) {
        setState(() {
          thread = th;
          if (selectedMode == 'cover') selectedBook = entry;
          images = [];
          question.clear();
          tab = 2;
          mode = 'chat';
        });
        scrollDown();
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> delete(Entry e) async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Usunąć materiał?'),
                content: const Text('Usunięcie dotyczy lokalnej pamięci i zdjęć.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Anuluj')),
                  FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Usuń'))
                ]));
    if (ok != true) return;
    memory.remove(e);
    if (selectedBook == e) selectedBook = null;
    await persist();
    for (final p in e.photos) {
      final f = File(p);
      if (await f.exists()) await f.delete();
    }
    if (mounted) setState(() {});
  }

  Future<void> pickSubject() async {
    final id = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: surface,
        builder: (c) => SafeArea(
            child: SizedBox(
                height: MediaQuery.of(c).size.height * .75,
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  const Text('Wybierz przedmiot', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  for (final s in subjects)
                    ListTile(
                        leading: Icon(s.icon, color: s.color),
                        title: Text(s.name),
                        trailing: s.id == subjectId ? const Icon(Icons.check, color: mint) : null,
                        onTap: () => Navigator.pop(c, s.id))
                ]))));
    if (id != null) await saveSubject(id);
  }

  Widget subjectButton() => ActionChip(
      avatar: Icon(subject.icon, color: subject.color, size: 18),
      label: Text(subject.name),
      onPressed: busy ? null : pickSubject);

  Widget tile(IconData icon, String title, String desc, VoidCallback onTap) => Card(
      child: ListTile(
          leading: Icon(icon, color: mint, size: 30),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(desc),
          trailing: const Icon(Icons.chevron_right),
          onTap: busy ? null : onTap));

  Widget heading(String a, String b) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(a, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -1)),
        const SizedBox(height: 6),
        Text(b, style: TextStyle(color: Colors.white.withValues(alpha: .65)))
      ]);

  Widget errorBox() => error.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.orange.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                const Icon(Icons.warning_amber, color: Colors.orangeAccent),
                const SizedBox(width: 10),
                Expanded(child: Text(error, style: const TextStyle(color: Colors.orangeAccent))),
                IconButton(onPressed: () => setState(() => error = ''), icon: const Icon(Icons.close, size: 18))
              ])));

  void startMode(String m, {String text = ''}) {
    setState(() {
      mode = m;
      question.text = text;
      tab = 1;
    });
  }

  Widget home() {
    final count = memory.where((e) => e.subject == subjectId).length;
    final recent = memory.where((e) => e.subject == subjectId).take(3).toList();
    return ListView(padding: const EdgeInsets.all(18), children: [
      Text(levelLabel.toUpperCase(), style: const TextStyle(color: mint, letterSpacing: 1.5, fontSize: 11)),
      const SizedBox(height: 10),
      heading('Każdy przedmiot staje się prosty.', 'Skanuj. Zrozum. Zapamiętaj. Zdaj.'),
      const SizedBox(height: 16),
      SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final s in subjects)
              Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                      avatar: Icon(s.icon, size: 18, color: s.color),
                      label: Text(s.name),
                      selected: s.id == subjectId,
                      onSelected: busy ? null : (_) => saveSubject(s.id)))
          ])),
      const SizedBox(height: 16),
      Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(colors: [subject.color.withValues(alpha: .35), const Color(0xff15302d)])),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(subject.icon, color: subject.color, size: 42),
            const SizedBox(height: 12),
            Text(subject.name, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
            Text('Zrób zdjęcie zadania lub strony – rozwiązanie krok po kroku. Zapisanych materiałów: $count.'),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(onPressed: busy ? null : () => startMode('solve'), icon: const Icon(Icons.camera_alt_outlined), label: const Text('Skanuj zadanie')),
              OutlinedButton.icon(
                  onPressed: busy ? null : () => setState(() {
                        mode = 'chat';
                        thread = '';
                        tab = 2;
                      }),
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Nowa rozmowa')),
            ])
          ])),
      const SizedBox(height: 14),
      tile(Icons.lightbulb_outline, 'Wytłumacz temat', 'Od podstaw, z przykładem i typowymi błędami', () => startMode('explain')),
      tile(Icons.rule, 'Sprawdź moje rozwiązanie', 'Zdjęcie zeszytu lub wypracowania – ocena i poprawki', () => startMode('check')),
      tile(Icons.workspace_premium_outlined, 'Matura / egzamin', 'Zadania w stylu CKE lub egzaminu zawodowego', () => startMode('exam')),
      tile(Icons.fact_check_outlined, 'Przygotuj sprawdzian', 'AI pyta, ty odpowiadasz, AI ocenia', () => startMode('quiz', text: 'Sprawdzian z tematu: ')),
      tile(Icons.style_outlined, 'Notatki i fiszki', 'Definicje, wzory, daty i fiszki do powtórek', () => startMode('notes')),
      tile(Icons.calendar_month_outlined, 'Plan nauki', 'Rozpiska powtórek do sprawdzianu', () => startMode('plan', text: 'Sprawdzian za 7 dni z tematu: ')),
      tile(Icons.menu_book, 'Moje podręczniki', 'Rozpoznaj okładkę i znajdź działy', () => startMode('cover')),
      if (recent.isNotEmpty) ...[
        const SizedBox(height: 14),
        const Text('Ostatnio', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        for (final e in recent)
          Card(
              child: ListTile(
                  dense: true,
                  leading: Icon(Icons.history, color: subject.color),
                  title: Text(e.question, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(modes[e.mode] ?? e.mode),
                  onTap: () => setState(() {
                        thread = e.thread;
                        mode = 'chat';
                        tab = 2;
                      })))
      ],
      errorBox()
    ]);
  }

  Widget scanner() => ListView(padding: const EdgeInsets.all(18), children: [
        heading('AI Vision', 'Dodaj do 5 zdjęć książki, zeszytu lub notatek.'),
        const SizedBox(height: 10),
        Align(alignment: Alignment.centerLeft, child: subjectButton()),
        const SizedBox(height: 10),
        Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: mint.withValues(alpha: .4))),
            child: Column(children: [
              if (images.isEmpty) const Icon(Icons.center_focus_weak, size: 85, color: mint),
              if (images.isNotEmpty)
                SizedBox(
                    height: 130,
                    child: ListView(scrollDirection: Axis.horizontal, children: [
                      for (var i = 0; i < images.length; i++)
                        Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Stack(children: [
                              ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(File(images[i].path), width: 100, height: 125, fit: BoxFit.cover)),
                              Positioned(
                                  top: 0,
                                  right: 0,
                                  child: IconButton.filled(onPressed: busy ? null : () => setState(() => images.removeAt(i)), icon: const Icon(Icons.close)))
                            ]))
                    ])),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: FilledButton.icon(onPressed: busy ? null : () => addPhoto(true), icon: const Icon(Icons.camera_alt), label: const Text('Aparat'))),
                const SizedBox(width: 8),
                Expanded(child: OutlinedButton.icon(onPressed: busy ? null : () => addPhoto(false), icon: const Icon(Icons.photo_library), label: const Text('Galeria')))
              ])
            ])),
        const SizedBox(height: 16),
        const Text('Co mam zrobić?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Wrap(
            spacing: 8,
            runSpacing: 8,
            children: modes.entries
                .map((e) => ChoiceChip(label: Text(e.value), selected: mode == e.key, onSelected: busy ? null : (_) => setState(() => mode = e.key)))
                .toList()),
        const SizedBox(height: 16),
        TextField(
            controller: question,
            enabled: !busy,
            minLines: 2,
            maxLines: 6,
            decoration: const InputDecoration(hintText: 'Polecenie lub treść zadania (opcjonalnie, gdy jest zdjęcie)')),
        const SizedBox(height: 8),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: web,
            onChanged: busy
                ? null
                : (v) async {
                    setState(() => web = v);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('web', v);
                  },
            title: const Text('Sprawdzaj w Google'),
            subtitle: const Text('AI dołączy źródła (wolniej, zużywa więcej limitu)')),
        const Text('Zdjęcia zostaną wysłane do AI dopiero po uruchomieniu analizy.', style: TextStyle(fontSize: 12, color: Colors.white60)),
        const SizedBox(height: 12),
        FilledButton.icon(
            onPressed: busy
                ? null
                : () {
                    thread = '';
                    runAI();
                  },
            icon: const Icon(Icons.auto_awesome),
            label: Text(busy ? 'Analizuję...' : 'Uruchom analizę (${modes[mode]})')),
        errorBox()
      ]);

  Future<void> speak(String s) async {
    try {
      final clean = s.replaceAll(RegExp(r'[#*_`>|]'), ' ').replaceAll(RegExp(r'\s+'), ' ');
      await tts.setLanguage('pl-PL');
      await tts.setSpeechRate(.45);
      await tts.speak(clean.length > 3900 ? clean.substring(0, 3900) : clean);
    } catch (e) {
      notify('Lektor niedostępny');
    }
  }

  Widget bubble(Entry e) {
    final s = subjectById(e.subject);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(
          alignment: Alignment.centerRight,
          child: Container(
              margin: const EdgeInsets.only(left: 40, bottom: 6, top: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xff285747), borderRadius: BorderRadius.circular(16)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(modes[e.mode] ?? e.mode, style: TextStyle(fontSize: 11, color: s.color)),
                Text(e.question),
                if (e.photos.isNotEmpty) Text('📷 ${e.photos.length}', style: const TextStyle(fontSize: 12, color: Colors.white60)),
              ]))),
      Card(
          child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                MarkdownBody(data: e.answer, selectable: true),
                if (e.sources.isNotEmpty) ...[
                  const Divider(),
                  const Text('Źródła:', style: TextStyle(fontWeight: FontWeight.bold)),
                  ...e.sources.map((u) => SelectableText(u, style: const TextStyle(fontSize: 12, color: mint)))
                ],
                Row(children: [
                  IconButton(tooltip: 'Czytaj', onPressed: () => speak(e.answer), icon: const Icon(Icons.volume_up)),
                  IconButton(tooltip: 'Stop', onPressed: () => tts.stop(), icon: const Icon(Icons.stop)),
                  IconButton(
                      tooltip: 'Kopiuj',
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: e.answer));
                        notify('Skopiowano');
                      },
                      icon: const Icon(Icons.copy)),
                  const Spacer(),
                  Text(e.date.length >= 16 ? e.date.substring(11, 16) : '', style: const TextStyle(color: Colors.white38, fontSize: 12))
                ])
              ])))
    ]);
  }

  Widget tutor() {
    final list = threadEntries;
    final quick = [...subject.quick, ...generalQuick];
    return Column(children: [
      Expanded(
          child: ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(18, 12, 18, 12), children: [
        Row(children: [
          Expanded(child: heading('Korepetytor AI', levelLabel)),
          IconButton.filledTonal(
              tooltip: 'Nowa rozmowa',
              onPressed: busy
                  ? null
                  : () => setState(() {
                        thread = '';
                        mode = 'chat';
                      }),
              icon: const Icon(Icons.add_comment_outlined))
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          subjectButton(),
          if (selectedBook != null) InputChip(label: const Text('Kontekst: podręcznik'), onDeleted: () => setState(() => selectedBook = null)),
        ]),
        if (list.isEmpty)
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text('Cześć! Jestem korepetytorem z przedmiotu ${subject.name}. Zadaj pytanie, wklej treść zadania albo zrób zdjęcie. '
                      'Pamiętam całą rozmowę – możesz dopytywać.'))),
        for (final e in list) bubble(e),
        if (busy)
          const Padding(
              padding: EdgeInsets.all(16),
              child: Row(children: [SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)), SizedBox(width: 12), Text('Korepetytor myśli…')])),
        errorBox(),
      ])),
      Container(
          color: bg,
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: Column(children: [
            SizedBox(
                height: 40,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (final s in quick)
                    Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ActionChip(label: Text(s), onPressed: busy ? null : () => runAI(forcedMode: 'chat', text: s)))
                ])),
            const SizedBox(height: 6),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              IconButton.filledTonal(onPressed: busy ? null : () => startMode('solve'), icon: const Icon(Icons.camera_alt)),
              const SizedBox(width: 8),
              Expanded(
                  child: TextField(
                      controller: question,
                      minLines: 1,
                      maxLines: 5,
                      enabled: !busy,
                      decoration: const InputDecoration(hintText: 'Zadaj pytanie lub wpisz odpowiedź...', isDense: true))),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: busy ? null : () => runAI(forcedMode: 'chat'), icon: const Icon(Icons.send))
            ])
          ]))
    ]);
  }

  Widget library() {
    final term = search.text.toLowerCase();
    final list = memory
        .where((e) => (libFilter.isEmpty || e.subject == libFilter) && (e.question + ' ' + e.answer).toLowerCase().contains(term))
        .toList();
    final used = memory.map((e) => e.subject).toSet();
    return ListView(padding: const EdgeInsets.all(18), children: [
      heading('Mózg AI', 'Prywatna pamięć na urządzeniu • ${memory.length} materiałów'),
      const SizedBox(height: 14),
      TextField(
          controller: search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Szukaj w podręcznikach i notatkach')),
      const SizedBox(height: 10),
      SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(label: const Text('Wszystkie'), selected: libFilter.isEmpty, onSelected: (_) => setState(() => libFilter = ''))),
            for (final s in subjects.where((s) => used.contains(s.id)))
              Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                      avatar: Icon(s.icon, size: 16, color: s.color),
                      label: Text(s.name),
                      selected: libFilter == s.id,
                      onSelected: (_) => setState(() => libFilter = s.id)))
          ])),
      const SizedBox(height: 10),
      if (list.isEmpty) const Padding(padding: EdgeInsets.all(18), child: Text('Brak materiałów. Zeskanuj pierwszą stronę.')),
      for (final e in list)
        Card(
            child: Column(children: [
          ListTile(
              leading: Icon(e.mode == 'cover' ? Icons.menu_book : subjectById(e.subject).icon, color: subjectById(e.subject).color),
              title: Text(e.question, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text('${e.date.substring(0, 10)} • ${subjectById(e.subject).name} • ${modes[e.mode] ?? e.mode}'),
              onTap: () {
                setState(() {
                  subjectId = e.subject;
                  thread = e.thread;
                  if (e.mode == 'cover') selectedBook = e;
                  mode = 'chat';
                  tab = 2;
                });
                scrollDown();
              },
              trailing: IconButton(onPressed: busy ? null : () => delete(e), icon: const Icon(Icons.delete_outline))),
          if (e.mode == 'cover' || e.mode == 'contents')
            for (final line in e.answer.split('\n').where((x) => x.trim().replaceAll('*', '').startsWith('DZIAŁ:')))
              ListTile(
                  dense: true,
                  title: Text(line.replaceAll('*', '').replaceFirst('DZIAŁ:', '').trim()),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: busy
                      ? null
                      : () {
                          setState(() {
                            subjectId = e.subject;
                            selectedBook = e;
                            thread = '';
                            tab = 2;
                          });
                          runAI(forcedMode: 'explain', text: 'Wytłumacz ' + line.replaceAll('*', '').trim());
                        })
        ]))
    ]);
  }

  Future<void> cloudAction(String action) async {
    if (busy || root == null) return;
    if (action == 'upload' || action == 'restore') {
      final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
                  title: Text(action == 'upload' ? 'Zapisz kopię Google' : 'Przywróć pamięć Google'),
                  content: Text(action == 'upload'
                      ? 'Zdjęcia, zadania i notatki zostaną zapisane na wybranym koncie Google Drive.'
                      : 'Najnowsza kopia z wybranego konta uzupełni brakujące lokalne materiały. Nie usunie obecnych wpisów.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Anuluj')),
                    FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Kontynuuj'))
                  ]));
      if (ok != true || !mounted) return;
    }
    setState(() => busy = true);
    try {
      if (action == 'login') {
        await cloud.headers();
        notify('Google: ' + (cloud.email ?? ''));
      }
      if (action == 'logout') {
        await cloud.disconnect();
        notify('Wylogowano Google');
      }
      if (action == 'upload') {
        final rows = <Map<String, dynamic>>[];
        var size = 0;
        for (final e in memory) {
          final imgs = <String>[];
          for (final p in e.photos) {
            final file = File(p);
            if (!await file.exists()) continue;
            final b = base64Encode(await file.readAsBytes());
            size += b.length;
            if (size > GoogleBackup.limit) throw Exception('Kopia przekracza 30 MB. Usuń część zdjęć z pamięci.');
            imgs.add(b);
          }
          rows.add({...e.toJson(), 'photos': imgs});
        }
        await cloud.upload({'schema': 2, 'created': DateTime.now().toUtc().toIso8601String(), 'entries': rows});
        notify('Kopia zapisana: ' + (cloud.email ?? ''));
      }
      if (action == 'restore') {
        final snapshot = await cloud.download();
        if ((snapshot['schema'] != 1 && snapshot['schema'] != 2) || snapshot['entries'] is! List) throw Exception('Nieobsługiwany format kopii.');
        final existing = memory.map((e) => e.id).toSet();
        final pending = <Entry>[];
        for (final rawRow in snapshot['entries'] as List) {
          final data = Map<String, dynamic>.from(rawRow as Map);
          final id = data['id'];
          if (id is! String || !RegExp(r'^[0-9]{1,24}$').hasMatch(id)) throw Exception('Błędny identyfikator kopii.');
          if (existing.contains(id)) continue;
          final pics = List<String>.from(data['photos'] ?? []);
          if (pics.length > 5) throw Exception('Nieprawidłowe zdjęcia w kopii.');
          final local = <String>[];
          for (var i = 0; i < pics.length; i++) {
            final bytes = base64Decode(pics[i]);
            final mime = mimeOf(bytes);
            if (bytes.length > 6000000 || mime == null) throw Exception('Nieprawidłowe zdjęcie w kopii.');
            final ext = mime == 'image/png' ? 'png' : (mime == 'image/webp' ? 'webp' : 'jpg');
            final file = File(root!.path + '/' + id + '_' + i.toString() + '.' + ext);
            await file.writeAsBytes(bytes);
            local.add(file.path);
          }
          data['photos'] = local;
          pending.add(Entry.fromJson(data));
          existing.add(id);
        }
        memory.addAll(pending);
        memory.sort((a, b) => b.date.compareTo(a.date));
        await persist();
        notify('Przywrócono ' + pending.length.toString() + ' materiałów.');
      }
    } catch (e) {
      notify(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget settings() => SettingsPanel(
      endpoint: endpoint,
      token: token,
      model: model,
      school: school,
      grade: grade,
      scope: scope,
      style: style,
      googleEmail: cloud.email,
      cloudBusy: busy,
      onCloud: cloudAction,
      onSave: (url, key, m, sch, g, sc, st) async {
        if (url.isNotEmpty) {
          final u = Uri.tryParse(url);
          if (u == null || u.scheme != 'https' || u.host.isEmpty) {
            notify('Podaj adres HTTPS.');
            return;
          }
        }
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('endpoint', url);
        await prefs.setString('model', m.isEmpty ? GeminiClient.defaultModel : m);
        await prefs.setString('school', sch);
        await prefs.setInt('grade', g);
        await prefs.setString('scope', sc);
        await prefs.setString('style', st);
        await storage.write(key: 'token', value: key);
        if (mounted) {
          setState(() {
            endpoint = url;
            token = key;
            model = m.isEmpty ? GeminiClient.defaultModel : m;
            school = sch;
            grade = g;
            scope = sc;
            style = st;
          });
        }
        notify('Ustawienia zapisane.');
      });

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          backgroundColor: bg,
          title: InkWell(
            onTap: busy ? null : pickSubject,
            child: Row(children: [
              Icon(subject.icon, color: subject.color, size: 30),
              const SizedBox(width: 10),
              Flexible(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('SZKOŁA AI', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
                Text(subject.name.toUpperCase() + ' ▾', style: TextStyle(fontSize: 10, color: subject.color, letterSpacing: 1), overflow: TextOverflow.ellipsis)
              ]))
            ]),
          ),
          actions: [IconButton(onPressed: busy ? null : () => go(4), icon: const Icon(Icons.settings_outlined))]),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              if (busy) const LinearProgressIndicator(),
              Expanded(child: [home, scanner, tutor, library, settings][tab]())
            ]),
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: busy ? null : go, destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Start'),
        NavigationDestination(icon: Icon(Icons.document_scanner_outlined), label: 'Skaner'),
        NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'AI'),
        NavigationDestination(icon: Icon(Icons.psychology_outlined), label: 'Pamięć'),
        NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Ustawienia')
      ]));

  @override
  void dispose() {
    question.dispose();
    search.dispose();
    scroll.dispose();
    tts.stop();
    super.dispose();
  }
}

class SettingsPanel extends StatefulWidget {
  final String endpoint, token, model, school, scope, style;
  final int grade;
  final String? googleEmail;
  final bool cloudBusy;
  final Future<void> Function(String) onCloud;
  final Future<void> Function(String, String, String, String, int, String, String) onSave;
  const SettingsPanel(
      {super.key,
      required this.endpoint,
      required this.token,
      required this.model,
      required this.school,
      required this.grade,
      required this.scope,
      required this.style,
      required this.googleEmail,
      required this.cloudBusy,
      required this.onCloud,
      required this.onSave});
  @override
  State<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  late final TextEditingController url = TextEditingController(text: widget.endpoint),
      key = TextEditingController(text: widget.token),
      model = TextEditingController(text: widget.model);
  late String school = widget.school, scope = widget.scope, style = widget.style;
  late int grade = widget.grade;

  Widget label(String s) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 8), child: Text(s, style: const TextStyle(fontWeight: FontWeight.bold)));

  Widget choices(List<String> items, String value, void Function(String) onPick) => Wrap(
      spacing: 8, runSpacing: 8, children: [for (final i in items) ChoiceChip(label: Text(i), selected: value == i, onSelected: (_) => setState(() => onPick(i)))]);

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
        const Text('Ustawienia', style: TextStyle(fontSize: 29, fontWeight: FontWeight.bold)),
        label('Szkoła'),
        choices(schools.keys.toList(), school, (v) {
          school = v;
          if (grade > schools[v]!) grade = schools[v]!;
        }),
        label('Klasa'),
        choices([for (var i = 1; i <= schools[school]!; i++) '$i'], '$grade', (v) => grade = int.parse(v)),
        label('Zakres'),
        choices(scopes, scope, (v) => scope = v),
        label('Sposób tłumaczenia'),
        choices(styles, style, (v) => style = v),
        label('Google Gemini • konfiguracja'),
        TextField(controller: key, obscureText: true, decoration: const InputDecoration(labelText: 'Własny klucz Gemini / token serwera')),
        const SizedBox(height: 12),
        TextField(controller: model, decoration: const InputDecoration(labelText: 'Model Gemini', hintText: GeminiClient.defaultModel)),
        const SizedBox(height: 12),
        TextField(
            controller: url,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(labelText: 'Serwer HTTPS (opcjonalny)', hintText: 'Puste = własny klucz Gemini')),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: () => widget.onSave(url.text.trim(), key.text.trim(), model.text.trim(), school, grade, scope, style),
            child: const Text('Zapisz ustawienia')),
        const SizedBox(height: 16),
        const Text(
            'Tryb osobisty: utwórz własny klucz na aistudio.google.com/apikey i pozostaw adres serwera pusty. Klucz jest zapisany w bezpiecznym magazynie telefonu, ale nie jest odporny na przejęcie urządzenia; ustaw limity i nie udostępniaj klucza. W produkcji używaj serwera HTTPS i jego tokena. AI może popełniać błędy – sprawdzaj ważne wyniki.',
            style: TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 24),
        const Text('Google Drive', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
        Text(widget.googleEmail ?? 'Nie połączono konta Gmail'),
        const Text('Prywatna kopia materiałów i zdjęć. Bez dostępu do poczty.'),
        const SizedBox(height: 10),
        OutlinedButton.icon(
            onPressed: widget.cloudBusy ? null : () => widget.onCloud('login'), icon: const Icon(Icons.account_circle_outlined), label: const Text('Połącz konto Google')),
        FilledButton.icon(
            onPressed: widget.cloudBusy ? null : () => widget.onCloud('upload'), icon: const Icon(Icons.cloud_upload_outlined), label: const Text('Zapisz kopię na Drive')),
        OutlinedButton.icon(
            onPressed: widget.cloudBusy ? null : () => widget.onCloud('restore'),
            icon: const Icon(Icons.cloud_download_outlined),
            label: const Text('Przywróć najnowszą kopię')),
        TextButton(onPressed: widget.cloudBusy ? null : () => widget.onCloud('logout'), child: const Text('Wyloguj Google')),
        const SizedBox(height: 20),
        const Text('CCTVG SZKOŁA AI • GEMINI • $version', style: TextStyle(color: mint))
      ]);

  @override
  void dispose() {
    url.dispose();
    key.dispose();
    model.dispose();
    super.dispose();
  }
}
