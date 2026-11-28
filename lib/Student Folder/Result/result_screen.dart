import 'package:flutter/material.dart';
import '../../services/authenticated_api.dart';
import '../../theme/app_colors.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _loading = true;
  String? _error;
  String? _selectedTerm;
  List<Map<String, dynamic>> _rows = [];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    final result = await AuthenticatedApi.get('/api/results');
    if (!mounted) return;
    if (result['success'] != true || result['data'] is! List) {
      setState(() { _loading = false; _error = result['message']?.toString() ?? 'Could not load results'; });
      return;
    }
    final rows = (result['data'] as List).cast<Map<String, dynamic>>();
    final terms = rows.map((row) => ((row['offering'] as Map<String, dynamic>?)?['term'] ?? '').toString())
        .where((term) => term.isNotEmpty).toSet().toList()..sort();
    setState(() {
      _rows = rows;
      _selectedTerm = terms.contains(_selectedTerm) ? _selectedTerm : (terms.isEmpty ? null : terms.last);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final terms = _rows.map((row) => ((row['offering'] as Map<String, dynamic>?)?['term'] ?? '').toString())
        .where((term) => term.isNotEmpty).toSet().toList()..sort();
    final visible = _rows.where((row) => (row['offering'] as Map<String, dynamic>?)?['term'] == _selectedTerm).toList();
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final row in visible) { groups.putIfAbsent(row['offering_id'].toString(), () => []).add(row); }

    return Scaffold(
      backgroundColor: AppColors.background(dark),
      appBar: AppBar(title: const Text('Published results'), actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh), tooltip: 'Refresh')]),
      body: _loading ? const Center(child: CircularProgressIndicator())
        : _error != null ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_error!, textAlign: TextAlign.center), const SizedBox(height: 12), ElevatedButton(onPressed: _load, child: const Text('Retry')),
          ])))
        : RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.all(16), children: [
            if (terms.isNotEmpty) DropdownButtonFormField<String>(
              value: _selectedTerm,
              decoration: const InputDecoration(labelText: 'Academic term', border: OutlineInputBorder()),
              items: terms.map((term) => DropdownMenuItem(value: term, child: Text(term))).toList(),
              onChanged: (term) => setState(() => _selectedTerm = term),
            ),
            const SizedBox(height: 16),
            if (groups.isEmpty) const Padding(padding: EdgeInsets.all(32), child: Text('No published results are available for this term.', textAlign: TextAlign.center)),
            ...groups.values.map((marks) {
              final offering = marks.first['offering'] as Map<String, dynamic>? ?? {};
              final rawCourse = offering['courses'];
              final course = rawCourse is List ? (rawCourse.isEmpty ? <String, dynamic>{} : rawCourse.first as Map<String, dynamic>)
                  : rawCourse is Map<String, dynamic> ? rawCourse : <String, dynamic>{};
              return Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${course['code'] ?? marks.first['course_code']} — ${course['title'] ?? ''}', style: Theme.of(context).textTheme.titleMedium),
                Text('Session ${offering['session'] ?? '—'} · Term ${offering['term'] ?? '—'}'),
                const Divider(),
                ...marks.map((mark) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Expanded(child: Text(mark['exam_type'].toString())),
                  Text('${mark['marks']} / ${mark['total_marks']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                ]))),
              ])));
            }),
          ])),
    );
  }
}
