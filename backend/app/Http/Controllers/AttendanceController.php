<?php

namespace App\Http\Controllers;

use App\Models\AttendanceRecord;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;

class AttendanceController extends Controller
{
    public function getSummary(Request $request)
    {
        $user = Auth::user();

        $summary = AttendanceRecord::where('user_id', $user->id)
            ->selectRaw('status, COUNT(*) as count')
            ->groupBy('status')
            ->pluck('count', 'status')
            ->toArray();

        return response()->json([
            'present' => $summary['present'] ?? 0,
            'absent' => $summary['absent'] ?? 0,
            'late' => $summary['late'] ?? 0,
            'excused' => $summary['excused'] ?? 0,
        ]);
    }

    public function getHistory(Request $request)
    {
        $user = Auth::user();

        $limit = $request->get('limit', 10); // Default to 10 recent records

        $history = AttendanceRecord::where('user_id', $user->id)
            ->with(['schedule.subject', 'schedule.classModel'])
            ->orderBy('date', 'desc')
            ->orderBy('check_in_time', 'desc')
            ->limit($limit)
            ->get()
            ->map(function ($record) {
                return [
                    'id' => $record->id,
                    'date' => $record->date->format('Y-m-d'),
                    'check_in_time' => $record->check_in_time?->format('H:i:s'),
                    'check_out_time' => $record->check_out_time?->format('H:i:s'),
                    'status' => $record->status,
                    'subject' => $record->schedule?->subject?->name ?? 'Demo Subject',
                    'class' => $record->schedule?->classModel?->name ?? 'Demo Class',
                    'face_verified' => $record->face_verified,
                ];
            });

        return response()->json($history);
    }
}