import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import 'face_enrollment_screen.dart';
import 'attendance_screen.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  Map<String, dynamic>? _attendanceSummary;
  List<dynamic>? _attendanceHistory;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final apiService = ApiService();
      final summary = await apiService.getAttendanceSummary();
      final history = await apiService.getAttendanceHistory(limit: 10);

      setState(() {
        _attendanceSummary = summary;
        _attendanceHistory = history;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load data: $e')),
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
        title: const Text('Student Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authProvider.logout();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Welcome Section
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome, ${user.name}!',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 8),
                            Text('Role: ${user.role}'),
                            Text('Email: ${user.email}'),
                            if (user.phone != null) Text('Phone: ${user.phone}'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Attendance Summary
                    Text(
                      'Attendance Summary',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    if (_attendanceSummary != null)
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isSmallScreen = constraints.maxWidth < 600;
                          return isSmallScreen
                              ? Column(
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildSummaryCard(
                                            'Present',
                                            _attendanceSummary!['present'] ?? 0,
                                            Colors.green,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: _buildSummaryCard(
                                            'Absent',
                                            _attendanceSummary!['absent'] ?? 0,
                                            Colors.red,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    _buildSummaryCard(
                                      'Late',
                                      _attendanceSummary!['late'] ?? 0,
                                      Colors.orange,
                                    ),
                                  ],
                                )
                              : Row(
                                  children: [
                                    Expanded(
                                      child: _buildSummaryCard(
                                        'Present',
                                        _attendanceSummary!['present'] ?? 0,
                                        Colors.green,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _buildSummaryCard(
                                        'Absent',
                                        _attendanceSummary!['absent'] ?? 0,
                                        Colors.red,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _buildSummaryCard(
                                        'Late',
                                        _attendanceSummary!['late'] ?? 0,
                                        Colors.orange,
                                      ),
                                    ),
                                  ],
                                );
                        },
                      ),
                    const SizedBox(height: 20),

                    // Recent Attendance History
                    Text(
                      'Recent Attendance History',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    if (_attendanceHistory != null && _attendanceHistory!.isNotEmpty)
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _attendanceHistory!.length,
                        itemBuilder: (context, index) {
                          final record = _attendanceHistory![index];
                          return Card(
                            child: ListTile(
                              title: Text('${record['subject']} - ${record['class']}'),
                              subtitle: Text(
                                '${record['date']} ${record['check_in_time'] ?? ''} - Status: ${record['status']}',
                              ),
                              trailing: Icon(
                                record['face_verified'] ? Icons.verified : Icons.error,
                                color: record['face_verified'] ? Colors.green : Colors.red,
                              ),
                            ),
                          );
                        },
                      )
                    else
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Text('No attendance records found.'),
                        ),
                      ),
                    const SizedBox(height: 20),

                    // Action Buttons
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isSmallScreen = constraints.maxWidth < 600;
                        return isSmallScreen
                            ? Column(
                                children: [
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(builder: (_) => const FaceEnrollmentScreen()),
                                        );
                                      },
                                      icon: const Icon(Icons.face),
                                      label: const Text('Enroll Face'),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(builder: (_) => const AttendanceScreen()),
                                        );
                                      },
                                      icon: const Icon(Icons.camera_alt),
                                      label: const Text('Mark Attendance'),
                                    ),
                                  ),
                                ],
                              )
                            : Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(builder: (_) => const FaceEnrollmentScreen()),
                                        );
                                      },
                                      icon: const Icon(Icons.face),
                                      label: const Text('Enroll Face'),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(builder: (_) => const AttendanceScreen()),
                                        );
                                      },
                                      icon: const Icon(Icons.camera_alt),
                                      label: const Text('Mark Attendance'),
                                    ),
                                  ),
                                ],
                              );
                      },
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSummaryCard(String title, int count, Color color) {
    return Card(
      color: color.withAlpha(26),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: TextStyle(color: color),
            ),
          ],
        ),
      ),
    );
  }
}