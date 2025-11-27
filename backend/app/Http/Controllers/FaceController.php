<?php

namespace App\Http\Controllers;

use App\Models\AttendanceRecord;
use App\Models\FaceData;
use App\Models\Schedule;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Google\Cloud\Vision\V1\ImageAnnotatorClient;
use Google\Cloud\Vision\V1\Feature;
use Google\Cloud\Vision\V1\Feature\Type as FeatureType;

class FaceController extends Controller
{
    public function enroll(Request $request)
    {
        \Log::info('Face enroll attempt', ['user_id' => $request->user()->id]);

        $request->validate([
            'face_image' => 'required|image|mimes:jpeg,png,jpg|max:2048', // 2MB max
        ]);

        $user = $request->user();

        // Check if user already has face data
        if (FaceData::where('user_id', $user->id)->exists()) {
            \Log::warning('Face already enrolled', ['user_id' => $user->id]);
            return response()->json(['message' => 'Face already enrolled'], 400);
        }

        $file = $request->file('face_image');
        $filename = Str::uuid() . '.' . $file->getClientOriginalExtension();
        $path = $file->storeAs('faces', $filename, 'public');

        FaceData::create([
            'user_id' => $user->id,
            'face_id' => $path,
            'enrolled_at' => now(),
        ]);

        \Log::info('Face enrolled successfully', ['user_id' => $user->id, 'path' => $path]);

        return response()->json(['message' => 'Face enrolled successfully'], 201);
    }

    public function recognize(Request $request)
    {
        \Log::info('Face recognition attempt', ['user_id' => $request->user()->id]);

        $request->validate([
            'face_image' => 'required|image|mimes:jpeg,png,jpg|max:2048',
            'latitude' => 'nullable|numeric|between:-90,90',
            'longitude' => 'nullable|numeric|between:-180,180',
        ]);

        $user = $request->user();

        // Check if user has enrolled face data
        $faceData = FaceData::where('user_id', $user->id)->first();
        if (!$faceData) {
            \Log::warning('Face recognition failed: Face not enrolled', ['user_id' => $user->id]);
            return response()->json(['message' => 'Face not enrolled'], 400);
        }

        $uploadedFile = $request->file('face_image');
        $uploadedImageContent = file_get_contents($uploadedFile->getRealPath());

        // Initialize Google Vision API
        $imageAnnotator = new ImageAnnotatorClient([
            'credentials' => config('services.google_vision.credentials') ?? env('GOOGLE_VISION_CREDENTIALS'),
        ]);

        // Detect faces in uploaded image
        $image = $imageAnnotator->createImage($uploadedImageContent);
        $features = [
            (new Feature())->setType(FeatureType::FACE_DETECTION),
        ];
        $response = $imageAnnotator->annotateImage($image, $features);
        $faces = $response->getFaceAnnotations();

        if (count($faces) === 0) {
            return response()->json(['message' => 'No face detected in image'], 400);
        }

        // For simplicity, assume face is recognized if a face is detected and user has enrolled
        // In a real implementation, you would compare face embeddings or features

        // For demo purposes, create attendance without requiring a schedule
        $today = now()->toDateString();

        // Check if attendance already marked today
        $existingAttendance = AttendanceRecord::where('user_id', $user->id)
            ->where('date', $today)
            ->first();

        if ($existingAttendance) {
            return response()->json(['message' => 'Attendance already marked today'], 400);
        }

        // Create attendance record with dummy schedule_id (0 for demo)
        AttendanceRecord::create([
            'user_id' => $user->id,
            'schedule_id' => 1, // Dummy schedule ID
            'date' => $today,
            'check_in_time' => now(),
            'location_lat' => $request->input('latitude'),
            'location_lng' => $request->input('longitude'),
            'face_verified' => true,
            'status' => 'present',
        ]);

        return response()->json(['message' => 'Attendance marked successfully'], 200);
    }
}