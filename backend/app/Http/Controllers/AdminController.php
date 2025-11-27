<?php

namespace App\Http\Controllers;

use App\Models\User;
use App\Models\ClassModel;
use App\Models\Schedule;
use App\Models\Subject;
use App\Models\AttendanceRecord;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class AdminController extends Controller
{
    // User CRUD (Students and Teachers)
    public function getUsers(Request $request)
    {
        $role = $request->query('role'); // 'student' or 'teacher'
        $query = User::query();

        if ($role) {
            $query->where('role', $role);
        }

        return response()->json($query->get());
    }

    public function createUser(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|string|email|max:255|unique:users',
            'password' => 'required|string|min:8',
            'role' => 'required|string|in:student,teacher,admin',
            'phone' => 'nullable|string|max:20',
        ]);

        $user = User::create([
            'name' => $request->name,
            'email' => $request->email,
            'password' => Hash::make($request->password),
            'role' => $request->role,
            'phone' => $request->phone,
        ]);

        return response()->json($user, 201);
    }

    public function updateUser(Request $request, $id)
    {
        $user = User::findOrFail($id);

        $request->validate([
            'name' => 'sometimes|required|string|max:255',
            'email' => 'sometimes|required|string|email|max:255|unique:users,email,' . $id,
            'password' => 'sometimes|required|string|min:8',
            'role' => 'sometimes|required|string|in:student,teacher,admin',
            'phone' => 'nullable|string|max:20',
        ]);

        $data = $request->only(['name', 'email', 'role', 'phone']);
        if ($request->has('password')) {
            $data['password'] = Hash::make($request->password);
        }

        $user->update($data);

        return response()->json($user);
    }

    public function deleteUser($id)
    {
        $user = User::findOrFail($id);
        $user->delete();

        return response()->json(['message' => 'User deleted successfully']);
    }

    // Subject CRUD
    public function getSubjects()
    {
        return response()->json(Subject::all());
    }

    public function createSubject(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:255',
            'code' => 'required|string|max:50|unique:subjects',
            'description' => 'nullable|string',
        ]);

        $subject = Subject::create($request->all());

        return response()->json($subject, 201);
    }

    public function updateSubject(Request $request, $id)
    {
        $subject = Subject::findOrFail($id);

        $request->validate([
            'name' => 'sometimes|required|string|max:255',
            'code' => 'sometimes|required|string|max:50|unique:subjects,code,' . $id,
            'description' => 'nullable|string',
        ]);

        $subject->update($request->all());

        return response()->json($subject);
    }

    public function deleteSubject($id)
    {
        $subject = Subject::findOrFail($id);
        $subject->delete();

        return response()->json(['message' => 'Subject deleted successfully']);
    }

    // Class CRUD
    public function getClasses()
    {
        return response()->json(ClassModel::with(['teacher', 'subject'])->get());
    }

    public function createClass(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:255',
            'teacher_id' => 'required|exists:users,id',
            'subject_id' => 'required|exists:subjects,id',
            'academic_year' => 'required|string|max:20',
            'semester' => 'required|string|max:20',
        ]);

        $class = ClassModel::create($request->all());

        return response()->json($class->load(['teacher', 'subject']), 201);
    }

    public function updateClass(Request $request, $id)
    {
        $class = ClassModel::findOrFail($id);

        $request->validate([
            'name' => 'sometimes|required|string|max:255',
            'teacher_id' => 'sometimes|required|exists:users,id',
            'subject_id' => 'sometimes|required|exists:subjects,id',
            'academic_year' => 'sometimes|required|string|max:20',
            'semester' => 'sometimes|required|string|max:20',
        ]);

        $class->update($request->all());

        return response()->json($class->load(['teacher', 'subject']));
    }

    public function deleteClass($id)
    {
        $class = ClassModel::findOrFail($id);
        $class->delete();

        return response()->json(['message' => 'Class deleted successfully']);
    }

    // Schedule CRUD
    public function getSchedules()
    {
        return response()->json(Schedule::with(['class'])->get());
    }

    public function createSchedule(Request $request)
    {
        $request->validate([
            'class_id' => 'required|exists:classes,id',
            'day_of_week' => 'required|integer|between:1,7',
            'start_time' => 'required|date_format:H:i',
            'end_time' => 'required|date_format:H:i|after:start_time',
            'location' => 'nullable|string|max:255',
        ]);

        $schedule = Schedule::create($request->all());

        return response()->json($schedule->load(['class']), 201);
    }

    public function updateSchedule(Request $request, $id)
    {
        $schedule = Schedule::findOrFail($id);

        $request->validate([
            'class_id' => 'sometimes|required|exists:classes,id',
            'day_of_week' => 'sometimes|required|integer|between:1,7',
            'start_time' => 'sometimes|required|date_format:H:i',
            'end_time' => 'sometimes|required|date_format:H:i|after:start_time',
            'location' => 'nullable|string|max:255',
        ]);

        $schedule->update($request->all());

        return response()->json($schedule->load(['class']));
    }

    public function deleteSchedule($id)
    {
        $schedule = Schedule::findOrFail($id);
        $schedule->delete();

        return response()->json(['message' => 'Schedule deleted successfully']);
    }

    // Reports
    public function getAttendanceReport(Request $request)
    {
        $classId = $request->query('class_id');
        $studentId = $request->query('student_id');
        $period = $request->query('period'); // 'week', 'month', 'semester'

        $query = AttendanceRecord::with(['user', 'schedule.class']);

        if ($classId) {
            $query->whereHas('schedule', function ($q) use ($classId) {
                $q->where('class_id', $classId);
            });
        }

        if ($studentId) {
            $query->where('user_id', $studentId);
        }

        if ($period) {
            $date = now();
            switch ($period) {
                case 'week':
                    $query->whereBetween('created_at', [$date->startOfWeek(), $date->endOfWeek()]);
                    break;
                case 'month':
                    $query->whereBetween('created_at', [$date->startOfMonth(), $date->endOfMonth()]);
                    break;
                case 'semester':
                    // Assuming semester is 6 months
                    $query->whereBetween('created_at', [$date->copy()->subMonths(6), $date]);
                    break;
            }
        }

        $records = $query->get();

        // Group by class/student and calculate summaries
        $summary = $records->groupBy(function ($record) {
            return $record->schedule->class->name . ' - ' . $record->user->name;
        })->map(function ($group) {
            $total = $group->count();
            $present = $group->where('status', 'present')->count();
            $absent = $group->where('status', 'absent')->count();
            $late = $group->where('status', 'late')->count();

            return [
                'total_sessions' => $total,
                'present' => $present,
                'absent' => $absent,
                'late' => $late,
                'attendance_rate' => $total > 0 ? round(($present / $total) * 100, 2) : 0,
            ];
        });

        return response()->json([
            'records' => $records,
            'summary' => $summary,
        ]);
    }

    public function getGlobalReport()
    {
        // Overall statistics
        $totalUsers = User::count();
        $totalStudents = User::where('role', 'student')->count();
        $totalTeachers = User::where('role', 'teacher')->count();
        $totalClasses = ClassModel::count();
        $totalSubjects = Subject::count();

        // Attendance statistics
        $totalAttendanceRecords = AttendanceRecord::count();
        $presentCount = AttendanceRecord::where('status', 'present')->count();
        $absentCount = AttendanceRecord::where('status', 'absent')->count();
        $lateCount = AttendanceRecord::where('status', 'late')->count();

        $overallAttendanceRate = $totalAttendanceRecords > 0
            ? round(($presentCount / $totalAttendanceRecords) * 100, 2)
            : 0;

        return response()->json([
            'overview' => [
                'total_users' => $totalUsers,
                'total_students' => $totalStudents,
                'total_teachers' => $totalTeachers,
                'total_classes' => $totalClasses,
                'total_subjects' => $totalSubjects,
            ],
            'attendance' => [
                'total_records' => $totalAttendanceRecords,
                'present' => $presentCount,
                'absent' => $absentCount,
                'late' => $lateCount,
                'overall_rate' => $overallAttendanceRate,
            ],
        ]);
    }
}