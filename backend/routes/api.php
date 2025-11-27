<?php

use App\Http\Controllers\AdminController;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\AttendanceController;
use App\Http\Controllers\FaceController;
use App\Http\Controllers\TeacherController;
use Illuminate\Support\Facades\Route;

// Handle CORS preflight requests
Route::options('/{any}', function () {
    return response()->json([], 200)
        ->header('Access-Control-Allow-Origin', '*')
        ->header('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS')
        ->header('Access-Control-Allow-Headers', 'Content-Type, Authorization, X-Requested-With');
})->where('any', '.*');

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);

Route::middleware('auth:sanctum')->group(function () {
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/user', [AuthController::class, 'user']);
    Route::post('/face/enroll', [FaceController::class, 'enroll']);
    Route::post('/face/recognize', [FaceController::class, 'recognize']);
    Route::get('/attendance/summary', [AttendanceController::class, 'getSummary']);
    Route::get('/attendance/history', [AttendanceController::class, 'getHistory']);

    // Teacher routes
    Route::get('/teacher/classes', [TeacherController::class, 'getClasses']);
    Route::get('/teacher/classes/{classId}/students', [TeacherController::class, 'getClassStudents']);
    Route::put('/teacher/classes/{classId}/students/{studentId}/attendance', [TeacherController::class, 'updateAttendance']);

    // Admin routes
    Route::middleware('admin')->group(function () {
        // User management
        Route::get('/admin/users', [AdminController::class, 'getUsers']);
        Route::post('/admin/users', [AdminController::class, 'createUser']);
        Route::put('/admin/users/{id}', [AdminController::class, 'updateUser']);
        Route::delete('/admin/users/{id}', [AdminController::class, 'deleteUser']);

        // Subject management
        Route::get('/admin/subjects', [AdminController::class, 'getSubjects']);
        Route::post('/admin/subjects', [AdminController::class, 'createSubject']);
        Route::put('/admin/subjects/{id}', [AdminController::class, 'updateSubject']);
        Route::delete('/admin/subjects/{id}', [AdminController::class, 'deleteSubject']);

        // Class management
        Route::get('/admin/classes', [AdminController::class, 'getClasses']);
        Route::post('/admin/classes', [AdminController::class, 'createClass']);
        Route::put('/admin/classes/{id}', [AdminController::class, 'updateClass']);
        Route::delete('/admin/classes/{id}', [AdminController::class, 'deleteClass']);

        // Schedule management
        Route::get('/admin/schedules', [AdminController::class, 'getSchedules']);
        Route::post('/admin/schedules', [AdminController::class, 'createSchedule']);
        Route::put('/admin/schedules/{id}', [AdminController::class, 'updateSchedule']);
        Route::delete('/admin/schedules/{id}', [AdminController::class, 'deleteSchedule']);

        // Reports
        Route::get('/admin/reports/attendance', [AdminController::class, 'getAttendanceReport']);
        Route::get('/admin/reports/global', [AdminController::class, 'getGlobalReport']);
    });
});