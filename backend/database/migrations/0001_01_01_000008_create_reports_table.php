<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('reports', function (Blueprint $table) {
            $table->id();
            $table->enum('type', ['attendance_summary', 'student_report', 'class_report']);
            $table->foreignId('generated_by')->constrained('users')->onDelete('cascade');
            $table->json('parameters');
            $table->string('file_path')->nullable();
            $table->timestamps();

            $table->index(['generated_by', 'type']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('reports');
    }
};