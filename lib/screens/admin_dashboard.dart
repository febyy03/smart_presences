import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
// removed unused import

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _apiService = ApiService();

  List<dynamic> _students = [];
  List<dynamic> _teachers = [];
  List<dynamic> _classes = [];
  List<dynamic> _schedules = [];
  Map<String, dynamic> _globalReport = {};

  bool _isLoadingStudents = false;
  bool _isLoadingTeachers = false;
  bool _isLoadingClasses = false;
  bool _isLoadingSchedules = false;
  bool _isLoadingReport = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadInitialData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _loadStudents(),
      _loadTeachers(),
      _loadClasses(),
      _loadSchedules(),
      _loadGlobalReport(),
    ]);
  }

  Future<void> _loadStudents() async {
    setState(() => _isLoadingStudents = true);
    try {
      final students = await _apiService.getUsers(role: 'student');
      setState(() => _students = students);
    } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to load students: $e')),
          );
        }
    } finally {
      setState(() => _isLoadingStudents = false);
    }
  }

  Future<void> _loadTeachers() async {
    setState(() => _isLoadingTeachers = true);
    try {
      final teachers = await _apiService.getUsers(role: 'teacher');
      setState(() => _teachers = teachers);
    } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to load teachers: $e')),
          );
        }
    } finally {
      setState(() => _isLoadingTeachers = false);
    }
  }

  Future<void> _loadClasses() async {
    setState(() => _isLoadingClasses = true);
    try {
      final classes = await _apiService.getClasses();
      setState(() => _classes = classes);
    } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to load classes: $e')),
          );
        }
    } finally {
      setState(() => _isLoadingClasses = false);
    }
  }

  Future<void> _loadSchedules() async {
    setState(() => _isLoadingSchedules = true);
    try {
      final schedules = await _apiService.getSchedules();
      setState(() => _schedules = schedules);
    } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to load schedules: $e')),
          );
        }
    } finally {
      setState(() => _isLoadingSchedules = false);
    }
  }

  Future<void> _loadGlobalReport() async {
    setState(() => _isLoadingReport = true);
    try {
      final report = await _apiService.getGlobalReport();
      setState(() => _globalReport = report);
    } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to load report: $e')),
          );
        }
    } finally {
      setState(() => _isLoadingReport = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    // Additional check to ensure only admins can access this screen
    if (!authProvider.isAdmin) {
      return Scaffold(
        body: const Center(
          child: Text('Access denied. Admin privileges required.'),
        ),
      );
    }


    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authProvider.logout();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Students', icon: Icon(Icons.school)),
            Tab(text: 'Teachers', icon: Icon(Icons.person)),
            Tab(text: 'Classes', icon: Icon(Icons.class_)),
            Tab(text: 'Schedules', icon: Icon(Icons.schedule)),
            Tab(text: 'Reports', icon: Icon(Icons.bar_chart)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStudentsTab(),
          _buildTeachersTab(),
          _buildClassesTab(),
          _buildSchedulesTab(),
          _buildReportsTab(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context, _tabController.index),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildStudentsTab() {
    return _buildUsersList(_students, _isLoadingStudents, 'student');
  }

  Widget _buildTeachersTab() {
    return _buildUsersList(_teachers, _isLoadingTeachers, 'teacher');
  }

  Widget _buildClassesTab() {
    return _isLoadingClasses
        ? const Center(child: CircularProgressIndicator())
        : ListView.builder(
            itemCount: _classes.length,
            itemBuilder: (context, index) {
              final classItem = _classes[index];
              return ListTile(
                title: Text(classItem['name'] ?? 'Unknown Class'),
                subtitle: Text(
                  'Teacher: ${classItem['teacher']?['name'] ?? 'Unknown'} | Subject: ${classItem['subject']?['name'] ?? 'Unknown'}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () => _showEditClassDialog(classItem),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => _deleteClass(classItem['id']),
                    ),
                  ],
                ),
              );
            },
          );
  }

  Widget _buildSchedulesTab() {
    return _isLoadingSchedules
        ? const Center(child: CircularProgressIndicator())
        : ListView.builder(
            itemCount: _schedules.length,
            itemBuilder: (context, index) {
              final schedule = _schedules[index];
              return ListTile(
                title: Text(schedule['class']?['name'] ?? 'Unknown Class'),
                subtitle: Text(
                  'Day: ${schedule['day_of_week']} | Time: ${schedule['start_time']} - ${schedule['end_time']}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () => _showEditScheduleDialog(schedule),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => _deleteSchedule(schedule['id']),
                    ),
                  ],
                ),
              );
            },
          );
  }

  Widget _buildReportsTab() {
    return _isLoadingReport
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Global Report',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                _buildReportCard('Overview', _globalReport['overview'] ?? {}),
                const SizedBox(height: 20),
                _buildReportCard('Attendance Statistics', _globalReport['attendance'] ?? {}),
              ],
            ),
          );
  }

  Widget _buildUsersList(List<dynamic> users, bool isLoading, String role) {
    return isLoading
        ? const Center(child: CircularProgressIndicator())
        : ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return ListTile(
                title: Text(user['name'] ?? 'Unknown'),
                subtitle: Text(user['email'] ?? ''),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () => _showEditUserDialog(user, role),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => _deleteUser(user['id'], role),
                    ),
                  ],
                ),
              );
            },
          );
  }

  Widget _buildReportCard(String title, Map<String, dynamic> data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ...data.entries.map((entry) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(entry.key.replaceAll('_', ' ').toUpperCase()),
                      Text(entry.value.toString()),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  void _showAddDialog(BuildContext context, int tabIndex) {
    switch (tabIndex) {
      case 0: // Students
        _showAddUserDialog('student');
        break;
      case 1: // Teachers
        _showAddUserDialog('teacher');
        break;
      case 2: // Classes
        _showAddClassDialog();
        break;
      case 3: // Schedules
        _showAddScheduleDialog();
        break;
      case 4: // Reports - no add functionality
        break;
    }
  }

  void _showAddUserDialog(String role) {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final phoneController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Add ${role == 'student' ? 'Student' : 'Teacher'}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
              ),
              TextField(
                controller: passwordController,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
              ),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'Phone (optional)'),
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await _apiService.createUser(
                  nameController.text,
                  emailController.text,
                  passwordController.text,
                  role,
                  phone: phoneController.text.isNotEmpty ? phoneController.text : null,
                );
                if (!mounted) return;
                Navigator.of(context).pop();
                if (role == 'student') {
                  await _loadStudents();
                } else {
                  await _loadTeachers();
                }
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${role == 'student' ? 'Student' : 'Teacher'} added successfully')),
                );
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to add ${role == 'student' ? 'student' : 'teacher'}: $e')),
                  );
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showAddClassDialog() {
    // TODO: Implement class creation dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Class creation coming soon')),
    );
  }

  void _showAddScheduleDialog() {
    // TODO: Implement schedule creation dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Schedule creation coming soon')),
    );
  }

  void _showEditUserDialog(Map<String, dynamic> user, String role) {
    final nameController = TextEditingController(text: user['name']);
    final emailController = TextEditingController(text: user['email']);
    final phoneController = TextEditingController(text: user['phone'] ?? '');

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Edit ${role == 'student' ? 'Student' : 'Teacher'}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
              ),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'Phone (optional)'),
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await _apiService.updateUser(
                  user['id'],
                  nameController.text,
                  emailController.text,
                  role,
                  phone: phoneController.text.isNotEmpty ? phoneController.text : null,
                );
                if (!mounted) return;
                Navigator.of(context).pop();
                if (role == 'student') {
                  await _loadStudents();
                } else {
                  await _loadTeachers();
                }
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${role == 'student' ? 'Student' : 'Teacher'} updated successfully')),
                );
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to update ${role == 'student' ? 'student' : 'teacher'}: $e')),
                  );
                }
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _showEditClassDialog(Map<String, dynamic> classItem) {
    // TODO: Implement class editing dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Class editing coming soon')),
    );
  }

  void _showEditScheduleDialog(Map<String, dynamic> schedule) {
    // TODO: Implement schedule editing dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Schedule editing coming soon')),
    );
  }

  Future<void> _deleteUser(int id, String role) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: Text('Are you sure you want to delete this ${role == 'student' ? 'student' : 'teacher'}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _apiService.deleteUser(id);
        if (!mounted) return;
        if (role == 'student') {
          await _loadStudents();
        } else {
          await _loadTeachers();
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${role == 'student' ? 'Student' : 'Teacher'} deleted successfully')),
        );
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete ${role == 'student' ? 'student' : 'teacher'}: $e')),
          );
        }
      }
    }
  }

  Future<void> _deleteClass(int id) async {
    // TODO: Implement class deletion
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Class deletion coming soon')),
    );
  }

  Future<void> _deleteSchedule(int id) async {
    // TODO: Implement schedule deletion
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Schedule deletion coming soon')),
    );
  }
}