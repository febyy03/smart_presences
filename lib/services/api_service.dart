import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://localhost:8000/api'; // Adjust to your Laravel backend URL

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> _setToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  Future<void> _removeToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  Future<Map<String, String>> _getHeaders() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<http.Response> get(String endpoint) async {
    final headers = await _getHeaders();
    final response = await http.get(Uri.parse('$baseUrl$endpoint'), headers: headers);
    return response;
  }

  Future<http.Response> post(String endpoint, Map<String, dynamic> data) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl$endpoint'),
      headers: headers,
      body: jsonEncode(data),
    );
    return response;
  }

  Future<http.Response> put(String endpoint, Map<String, dynamic> data) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl$endpoint'),
      headers: headers,
      body: jsonEncode(data),
    );
    return response;
  }

  Future<http.Response> delete(String endpoint) async {
    final headers = await _getHeaders();
    final response = await http.delete(Uri.parse('$baseUrl$endpoint'), headers: headers);
    return response;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await post('/login', {'email': email, 'password': password});
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      await _setToken(data['token']);
      return data;
    } else {
      throw Exception('Login failed: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> register(String name, String email, String password, String role, {String? phone}) async {
    final data = {
      'name': name,
      'email': email,
      'password': password,
      'role': role,
      if (phone != null) 'phone': phone,
    };
    final response = await post('/register', data);
    if (response.statusCode == 201) {
      final data = jsonDecode(response.body);
      await _setToken(data['token']);
      return data;
    } else {
      throw Exception('Registration failed: ${response.body}');
    }
  }

  Future<void> logout() async {
    await post('/logout', {});
    await _removeToken();
  }

  Future<Map<String, dynamic>> getUser() async {
    final response = await get('/user');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get user: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> enrollFace(File imageFile) async {
    final token = await _getToken();
    final uri = Uri.parse('$baseUrl/face/enroll');
    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(await http.MultipartFile.fromPath(
        'face_image',
        imageFile.path,
      ));

    final response = await request.send();
    final responseBody = await response.stream.bytesToString();

    if (response.statusCode == 201) {
      return jsonDecode(responseBody);
    } else {
      throw Exception('Face enrollment failed: $responseBody');
    }
  }

  Future<Map<String, dynamic>> markAttendance(File imageFile, {double? latitude, double? longitude}) async {
    final token = await _getToken();
    final uri = Uri.parse('$baseUrl/face/recognize');
    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(await http.MultipartFile.fromPath(
        'face_image',
        imageFile.path,
      ));

    if (latitude != null) {
      request.fields['latitude'] = latitude.toString();
    }
    if (longitude != null) {
      request.fields['longitude'] = longitude.toString();
    }

    final response = await request.send();
    final responseBody = await response.stream.bytesToString();

    if (response.statusCode == 200) {
      return jsonDecode(responseBody);
    } else {
      throw Exception('Attendance marking failed: $responseBody');
    }
  }

  Future<Map<String, dynamic>> getAttendanceSummary() async {
    final response = await get('/attendance/summary');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get attendance summary: ${response.body}');
    }
  }

  Future<List<dynamic>> getAttendanceHistory({int limit = 10}) async {
    final response = await get('/attendance/history?limit=$limit');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get attendance history: ${response.body}');
    }
  }

  Future<List<dynamic>> getTeacherClasses() async {
    final response = await get('/teacher/classes');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get teacher classes: ${response.body}');
    }
  }

  Future<List<dynamic>> getClassStudents(int classId) async {
    final response = await get('/teacher/classes/$classId/students');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get class students: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> updateStudentAttendance(int classId, int studentId, String status) async {
    final response = await put('/teacher/classes/$classId/students/$studentId/attendance', {'status': status});
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to update attendance: ${response.body}');
    }
  }

  // Admin methods
  Future<List<dynamic>> getUsers({String? role}) async {
    final endpoint = role != null ? '/admin/users?role=$role' : '/admin/users';
    final response = await get(endpoint);
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get users: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> createUser(String name, String email, String password, String role, {String? phone}) async {
    final response = await post('/admin/users', {
      'name': name,
      'email': email,
      'password': password,
      'role': role,
      if (phone != null) 'phone': phone,
    });
    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to create user: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> updateUser(int id, String name, String email, String role, {String? phone, String? password}) async {
    final data = {
      'name': name,
      'email': email,
      'role': role,
      if (phone != null) 'phone': phone,
      if (password != null) 'password': password,
    };
    final response = await put('/admin/users/$id', data);
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to update user: ${response.body}');
    }
  }

  Future<void> deleteUser(int id) async {
    final response = await delete('/admin/users/$id');
    if (response.statusCode != 200) {
      throw Exception('Failed to delete user: ${response.body}');
    }
  }

  Future<List<dynamic>> getSubjects() async {
    final response = await get('/admin/subjects');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get subjects: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> createSubject(String name, String code, {String? description}) async {
    final response = await post('/admin/subjects', {
      'name': name,
      'code': code,
      if (description != null) 'description': description,
    });
    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to create subject: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> updateSubject(int id, String name, String code, {String? description}) async {
    final response = await put('/admin/subjects/$id', {
      'name': name,
      'code': code,
      if (description != null) 'description': description,
    });
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to update subject: ${response.body}');
    }
  }

  Future<void> deleteSubject(int id) async {
    final response = await delete('/admin/subjects/$id');
    if (response.statusCode != 200) {
      throw Exception('Failed to delete subject: ${response.body}');
    }
  }

  Future<List<dynamic>> getClasses() async {
    final response = await get('/admin/classes');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get classes: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> createClass(String name, int teacherId, int subjectId, String academicYear, String semester) async {
    final response = await post('/admin/classes', {
      'name': name,
      'teacher_id': teacherId,
      'subject_id': subjectId,
      'academic_year': academicYear,
      'semester': semester,
    });
    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to create class: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> updateClass(int id, String name, int teacherId, int subjectId, String academicYear, String semester) async {
    final response = await put('/admin/classes/$id', {
      'name': name,
      'teacher_id': teacherId,
      'subject_id': subjectId,
      'academic_year': academicYear,
      'semester': semester,
    });
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to update class: ${response.body}');
    }
  }

  Future<void> deleteClass(int id) async {
    final response = await delete('/admin/classes/$id');
    if (response.statusCode != 200) {
      throw Exception('Failed to delete class: ${response.body}');
    }
  }

  Future<List<dynamic>> getSchedules() async {
    final response = await get('/admin/schedules');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get schedules: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> createSchedule(int classId, int dayOfWeek, String startTime, String endTime, {String? location}) async {
    final response = await post('/admin/schedules', {
      'class_id': classId,
      'day_of_week': dayOfWeek,
      'start_time': startTime,
      'end_time': endTime,
      if (location != null) 'location': location,
    });
    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to create schedule: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> updateSchedule(int id, int classId, int dayOfWeek, String startTime, String endTime, {String? location}) async {
    final response = await put('/admin/schedules/$id', {
      'class_id': classId,
      'day_of_week': dayOfWeek,
      'start_time': startTime,
      'end_time': endTime,
      if (location != null) 'location': location,
    });
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to update schedule: ${response.body}');
    }
  }

  Future<void> deleteSchedule(int id) async {
    final response = await delete('/admin/schedules/$id');
    if (response.statusCode != 200) {
      throw Exception('Failed to delete schedule: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> getAttendanceReport({int? classId, int? studentId, String? period}) async {
    final queryParams = <String>[];
    if (classId != null) queryParams.add('class_id=$classId');
    if (studentId != null) queryParams.add('student_id=$studentId');
    if (period != null) queryParams.add('period=$period');
    final queryString = queryParams.isNotEmpty ? '?${queryParams.join('&')}' : '';

    final response = await get('/admin/reports/attendance$queryString');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get attendance report: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> getGlobalReport() async {
    final response = await get('/admin/reports/global');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get global report: ${response.body}');
    }
  }
}