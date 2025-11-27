import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  final ApiService _apiService = ApiService();
  List<dynamic> _classes = [];
  List<dynamic> _students = [];
  int? _selectedClassId;
  bool _isLoadingClasses = true;
  bool _isLoadingStudents = false;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    try {
      final classes = await _apiService.getTeacherClasses();
      setState(() {
        _classes = classes;
        _isLoadingClasses = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingClasses = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load classes: $e')),
        );
      }
    }
  }

  Future<void> _loadStudents(int classId) async {
    setState(() {
      _isLoadingStudents = true;
      _selectedClassId = classId;
    });
    try {
      final students = await _apiService.getClassStudents(classId);
      setState(() {
        _students = students;
        _isLoadingStudents = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingStudents = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load students: $e')),
        );
      }
    }
  }

  Future<void> _updateAttendance(int studentId, String status) async {
    if (_selectedClassId == null) return;

    try {
      await _apiService.updateStudentAttendance(_selectedClassId!, studentId, status);
      // Reload students to reflect changes
      await _loadStudents(_selectedClassId!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Attendance updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update attendance: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Teacher Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authProvider.logout();
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Welcome, ${user.name}!', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 20),
            Text('Your Classes:', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            _isLoadingClasses
                ? const Center(child: CircularProgressIndicator())
                : _classes.isEmpty
                    ? const Text('No classes assigned')
                    : Expanded(
                        child: ListView.builder(
                          itemCount: _classes.length,
                          itemBuilder: (context, index) {
                            final classItem = _classes[index];
                            return Card(
                              child: ListTile(
                                title: Text(classItem['name']),
                                subtitle: Text('${classItem['subject']} - ${classItem['academic_year']} Semester ${classItem['semester']}'),
                                onTap: () => _loadStudents(classItem['id']),
                                selected: _selectedClassId == classItem['id'],
                              ),
                            );
                          },
                        ),
                      ),
            if (_selectedClassId != null) ...[
              const SizedBox(height: 20),
              Text('Students in Selected Class:', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              _isLoadingStudents
                  ? const Center(child: CircularProgressIndicator())
                  : Expanded(
                      child: ListView.builder(
                        itemCount: _students.length,
                        itemBuilder: (context, index) {
                          final student = _students[index];
                          return Card(
                            child: ListTile(
                              title: Text(student['name']),
                              subtitle: Text(student['email']),
                              trailing: DropdownButton<String>(
                                value: student['attendance_status'] ?? 'not_marked',
                                items: const [
                                  DropdownMenuItem(value: 'not_marked', child: Text('Not Marked')),
                                  DropdownMenuItem(value: 'present', child: Text('Present')),
                                  DropdownMenuItem(value: 'absent', child: Text('Absent')),
                                  DropdownMenuItem(value: 'sick', child: Text('Sick')),
                                  DropdownMenuItem(value: 'permit', child: Text('Permit')),
                                ],
                                onChanged: (value) {
                                  if (value != null && value != 'not_marked') {
                                    _updateAttendance(student['id'], value);
                                  }
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ],
          ],
        ),
      ),
    );
  }
}