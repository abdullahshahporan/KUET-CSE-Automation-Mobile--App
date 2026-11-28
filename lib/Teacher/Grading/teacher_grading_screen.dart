import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/teacher_course.dart';
import '../models/enrolled_student.dart';
import '../services/teacher_course_service.dart';
import '../../Student Folder/models/course_model.dart';
import '../../shared/ui_helpers.dart';
import '../../theme/app_colors.dart';
import '../../services/authenticated_api.dart';

/// Teacher Grading screen - Course-specific
class TeacherGradingScreen extends StatefulWidget {
  final TeacherCourse? preSelectedCourse;

  const TeacherGradingScreen({super.key, this.preSelectedCourse});

  @override
  State<TeacherGradingScreen> createState() => _TeacherGradingScreenState();
}

class _TeacherGradingScreenState extends State<TeacherGradingScreen> {
  String? _selectedComponent;
  String _selectedSection = 'All';
  List<EnrolledStudent> _allStudents = [];
  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;
  final Map<String, TextEditingController> _controllers = {};
  List<Map<String, dynamic>> _savedMarks = [];

  TeacherCourse get course => widget.preSelectedCourse!;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) { controller.dispose(); }
    super.dispose();
  }

  Future<void> _loadStudents() async {
    final offeringId = course.offeringId;
    if (offeringId == null) {
      setState(() => _isLoading = false);
      return;
    }
    try {
      final students = await TeacherCourseService.getEnrolledStudents(courseCode: course.code, offeringId: offeringId);
      final result = await AuthenticatedApi.get('/api/results?offering_id=$offeringId');
      if (result['success'] != true) throw Exception(result['message'] ?? 'Could not load marks');
      final detail = result['data'] as Map<String, dynamic>;
      students.sort((a, b) => a.rollNo.compareTo(b.rollNo));
      if (!mounted) return;
      setState(() {
        _allStudents = students;
        _savedMarks = (detail['marks'] as List).cast<Map<String, dynamic>>();
        _loadError = null;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _loadError = e.toString(); _isLoading = false; });
    }
  }

  void _selectComponent(String name) {
    for (final controller in _controllers.values) { controller.dispose(); }
    _controllers.clear();
    for (final student in _allStudents) {
      Map<String, dynamic>? saved;
      for (final row in _savedMarks) {
        if (row['student_roll'] == student.rollNo && row['exam_type'] == name) { saved = row; break; }
      }
      _controllers[student.rollNo] = TextEditingController(text: saved == null ? '' : '${saved['marks']}');
    }
    setState(() => _selectedComponent = name);
  }

  List<EnrolledStudent> get _filteredStudents {
    if (_selectedSection == 'All') return _allStudents;
    return _allStudents.where((s) => (s.section ?? s.derivedSection) == _selectedSection).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final color = course.type == CourseType.theory
        ? AppColors.primary
        : AppColors.accent;

    return Scaffold(
      backgroundColor: AppColors.background(isDarkMode),
      appBar: AppBar(
        title: Text(
          '${course.code} - Grading',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.surface(isDarkMode),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(child: Text('Could not load grading data: $_loadError'))
          : _selectedComponent == null
              ? _buildComponentList(isDarkMode, color)
              : _buildMarksEntry(isDarkMode),
    );
  }

  Widget _buildComponentList(bool isDarkMode, Color color) {
    final components = course.type == CourseType.theory
        ? [
            {
              'name': 'CT-1',
              'max': 20,
              'icon': Icons.quiz,
              'color': AppColors.primary,
            },
            {
              'name': 'CT-2',
              'max': 10,
              'icon': Icons.quiz,
              'color': AppColors.info,
            },
            {
              'name': 'Spot Test',
              'max': 5,
              'icon': Icons.flash_on,
              'color': AppColors.warning,
            },
            {
              'name': 'Assignment',
              'max': 5,
              'icon': Icons.assignment,
              'color': AppColors.success,
            },
            {
              'name': 'Attendance',
              'max': 10,
              'icon': Icons.fact_check,
              'color': AppColors.teal,
            },
          ]
        : [
            {
              'name': 'Lab Task',
              'max': 50,
              'icon': Icons.task,
              'color': AppColors.accent,
            },
            {
              'name': 'Lab Report',
              'max': 20,
              'icon': Icons.description,
              'color': AppColors.teal,
            },
            {
              'name': 'Quiz',
              'max': 10,
              'icon': Icons.quiz,
              'color': AppColors.warning,
            },
            {
              'name': 'Lab Test',
              'max': 30,
              'icon': Icons.science,
              'color': AppColors.primary,
            },
          ];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Component',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary(isDarkMode),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _isSaving ? null : _publishMarks, child: const Text('Publish saved results')),
          const SizedBox(height: 12),
          ...components.map(
            (comp) => _buildComponentCard(
              comp['name'] as String,
              comp['max'] as int,
              comp['icon'] as IconData,
              comp['color'] as Color,
              isDarkMode,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComponentCard(
    String name,
    int max,
    IconData icon,
    Color color,
    bool isDarkMode,
  ) {
    return GestureDetector(
      onTap: () => _selectComponent(name),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface(isDarkMode),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border(isDarkMode)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(isDarkMode),
                    ),
                  ),
                  Text(
                    'Maximum: $max marks',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary(isDarkMode),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  Widget _buildMarksEntry(bool isDarkMode) {
    final students = _filteredStudents;
    final componentInfo = _getComponentInfo();

    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface(isDarkMode),
            border: Border(
              bottom: BorderSide(color: AppColors.border(isDarkMode)),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _selectedComponent = null),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedComponent!,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary(isDarkMode),
                      ),
                    ),
                    Text(
                      'Max: ${componentInfo['max']} marks',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary(isDarkMode),
                      ),
                    ),
                  ],
                ),
              ),
              // Section selector
              ...['All', ..._allStudents.map((student) => student.section ?? student.derivedSection).toSet()].map(
                (s) => Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedSection = s),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _selectedSection == s
                            ? AppColors.primary
                            : AppColors.surfaceElevated(isDarkMode),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _selectedSection == s
                              ? AppColors.primary
                              : AppColors.border(isDarkMode),
                        ),
                      ),
                      child: Text(
                        s,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _selectedSection == s
                              ? Colors.white
                              : AppColors.textSecondary(isDarkMode),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Student list
        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: students.length,
            itemBuilder: (context, index) {
              final student = students[index];
              return _buildStudentRow(
                student,
                componentInfo['max'] as int,
                isDarkMode,
              );
            },
          ),
        ),

        // Save button
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface(isDarkMode),
            border: Border(
              top: BorderSide(color: AppColors.border(isDarkMode)),
            ),
          ),
          child: SafeArea(
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveMarks,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Save Marks',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStudentRow(EnrolledStudent student, int maxMarks, bool isDarkMode) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface(isDarkMode),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border(isDarkMode)),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated(isDarkMode),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              student.rollNo.length >= 3
                  ? student.rollNo.substring(student.rollNo.length - 3)
                  : student.rollNo,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppColors.textPrimary(isDarkMode),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              student.fullName,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary(isDarkMode),
              ),
            ),
          ),
          SizedBox(
            width: 70,
            child: TextField(
              controller: _controllers[student.rollNo],
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textAlign: TextAlign.center,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
              ],
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                filled: true,
                fillColor: AppColors.surfaceElevated(isDarkMode),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.border(isDarkMode)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.border(isDarkMode)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.primary, width: 2),
                ),
                hintText: '0',
                hintStyle: TextStyle(color: AppColors.textMuted),
              ),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(isDarkMode),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _getComponentInfo() {
    final components = {
      'CT-1': {'max': 20},
      'CT-2': {'max': 10},
      'Spot Test': {'max': 5},
      'Assignment': {'max': 5},
      'Attendance': {'max': 10},
      'Lab Task': {'max': 50},
      'Lab Report': {'max': 20},
      'Quiz': {'max': 10},
      'Lab Test': {'max': 30},
    };
    return components[_selectedComponent] ?? {'max': 0};
  }

  Future<void> _saveMarks() async {
    final offeringId = course.offeringId;
    if (offeringId == null || _selectedComponent == null) return;
    final max = _getComponentInfo()['max'] as int;
    final records = <Map<String, dynamic>>[];
    for (final student in _filteredStudents) {
      final text = _controllers[student.rollNo]?.text.trim() ?? '';
      if (text.isEmpty) continue;
      final value = double.tryParse(text);
      if (value == null || value < 0 || value > max) {
        showAppSnackBar(context, message: 'Enter marks from 0 to $max for ${student.rollNo}.', isSuccess: false);
        return;
      }
      records.add({'student_roll': student.rollNo, 'exam_type': _selectedComponent,
        'marks': value, 'total_marks': max});
    }
    if (records.isEmpty) {
      showAppSnackBar(context, message: 'Enter at least one mark before saving.', isSuccess: false);
      return;
    }
    setState(() => _isSaving = true);
    final result = await AuthenticatedApi.post('/api/teacher-portal/marks', {
      'offering_id': offeringId, 'records': records,
    });
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (result['success'] != true || (result['errors'] is List && (result['errors'] as List).isNotEmpty)) {
      showAppSnackBar(context, message: result['message']?.toString() ?? 'Could not save marks.', isSuccess: false);
      return;
    }
    showAppSnackBar(context, message: '${records.length} draft marks saved. Publish when ready.');
    setState(() => _selectedComponent = null);
    await _loadStudents();
  }

  Future<void> _publishMarks() async {
    final offeringId = course.offeringId;
    if (offeringId == null || _savedMarks.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Publish results?'),
        content: const Text('All saved marks for this offering will become visible to enrolled students.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Publish')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isSaving = true);
    final result = await AuthenticatedApi.send('PATCH', '/api/results', {'offering_id': offeringId});
    if (!mounted) return;
    setState(() => _isSaving = false);
    showAppSnackBar(context, message: result['success'] == true
        ? (result['data'] is Map && result['data']['notificationWarning'] == true
            ? 'Results published, but some notifications could not be queued.'
            : 'Results published for this offering.')
        : result['message']?.toString() ?? 'Publish failed.', isSuccess: result['success'] == true);
    if (result['success'] == true) await _loadStudents();
  }
}
