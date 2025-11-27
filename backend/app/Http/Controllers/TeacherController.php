<?php

namespace App\Http\Controllers;

use App\Models\AttendanceRecord;
use App\Models\ClassModel;
use App\Models\Schedule;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Carbon\Carbon;

class TeacherController extends Controller
{
    public function getClasses(Request $request)
    {
        $user = Auth::user();

        if ($user->role !== 'teacher') {
            return response()->json(['error' => 'Unauthorized'], 403);
        }

        $classes = ClassModel::where('teacher_id', $user->id)
            ->with('subject')
            ->get()
            ->map(function ($class) {
                return [
                    'id' => $class->id,
                    'name' => $class->name,
                    'subject' => $class->subject->name,
                    'academic_year' => $class->academic_year,
                    'semester' => $class->semester,
                ];
            });

        return response()->json($classes);
    }

    public function getClassStudents(Request $request, $classId)
    {
        $user = Auth::user();

        if ($user->role !== 'teacher') {
            return response()->json(['error' => 'Unauthorized'], 403);
        }

        $class = ClassModel::where('id', $classId)->where('teacher_id', $user->id)->first();

        if (!$class) {
            return response()->json(['error' => 'Class not found'], 404);
        }

        $students = $class->students()->with('attendanceRecords')->get()->map(function ($student) use ($classId) {
            // Get today's attendance for this class
            $today = Carbon::today();
            $attendance = AttendanceRecord::where('user_id', $student->id)
                ->whereHas('schedule', function ($query) use ($classId) {
                    $query->where('class_id', $classId);
                })
                ->where('date', $today)
                ->first();

            return [
                'id' => $student->id,
                'name' => $student->name,
                'email' => $student->email,
                'phone' => $student->phone,
                'attendance_status' => $attendance ? $attendance->status : null,
                'attendance_id' => $attendance ? $attendance->id : null,
            ];
        });

        return response()->json($students);
    }

    public function updateAttendance(Request $request, $classId, $studentId)
    {
        $user = Auth::user();

        if ($user->role !== 'teacher') {
            return response()->json(['error' => 'Unauthorized'], 403);
        }

        $class = ClassModel::where('id', $classId)->where('teacher_id', $user->id)->first();

        if (!$class) {
            return response()->json(['error' => 'Class not found'], 404);
        }

        $request->validate([
            'status' => 'required|in:present,absent,sick,permit',
        ]);

        $today = Carbon::today();

        // Find or create attendance record for today
        // For manual attendance, we need a schedule. Let's assume the first schedule of the class for today
        $dayOfWeek = strtolower(Carbon::now()->format('l'));
        $schedule = Schedule::where('class_id', $classId)
            ->where('day_of_week', $dayOfWeek)
            ->first();

        if (!$schedule) {
            return response()->json(['error' => 'No schedule found for today'], 404);
        }

        $attendance = AttendanceRecord::updateOrCreate(
            [
                'user_id' => $studentId,
                'schedule_id' => $schedule->id,
                'date' => $today,
            ],
            [
                'status' => $request->status,
                'face_verified' => false, // Manual entry
                'notes' => 'Manual entry by teacher',
            ]
        );

        return response()->json([
            'message' => 'Attendance updated successfully',
            'attendance' => $attendance,
        ]);
    }
}