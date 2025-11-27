# Smart Presence App Architecture

## Overview
The Smart Presence app is a Flutter-based mobile application designed for automated attendance tracking in educational institutions using AI-powered face recognition. It supports multiple user roles (Student, Teacher, Admin) with secure, scalable backend services powered by Laravel.

## Tech Stack
- **Frontend**: Flutter (Dart) for cross-platform mobile development (Android, iOS)
- **Backend**: Laravel (PHP framework) for RESTful API development
- **Database**: MySQL or PostgreSQL for relational data storage
- **AI**: External face recognition service (Google Vision API or AWS Rekognition)
- **Authentication**: Laravel Sanctum for API token-based authentication
- **Hosting**: Cloud server (e.g., AWS EC2, DigitalOcean) with load balancing

## System Components
- **Mobile App**: User interface for all interactions, integrates camera for face capture and sends data to Laravel API
- **Laravel API Server**: Handles authentication, business logic, data management, and integration with external AI services
- **Database**: Stores user data, attendance records, and system configurations
- **External AI Service**: Processes face images for verification via API calls
- **Authentication Service**: Manages user login, registration, and role-based access control

## Architecture Diagram
```mermaid
graph TD
    A[Mobile App] --> B[Laravel API]
    B --> C[MySQL/PostgreSQL DB]
    B --> D[External AI Service]
    B --> E[Authentication Service]
    E --> C
```

## Data Flow
1. **Authentication Flow**: User enters credentials → App sends to Laravel API → Laravel verifies against DB → Returns JWT token → App stores token for session management.
2. **Attendance Check-in Flow**: User initiates check-in → App captures face image and location → Sends to Laravel API → Laravel calls external AI service for face verification → If verified, creates attendance record (user_id, timestamp, location) → Stores in DB.
3. **Reporting Flow**: Teacher/Admin requests data via API → Laravel queries DB based on permissions → Returns filtered data → App displays reports.

## API Endpoints
- **Authentication**: POST /api/login, POST /api/register, POST /api/logout
- **Users**: GET /api/users, POST /api/users, PUT /api/users/{id}, DELETE /api/users/{id}
- **Attendance**: GET /api/attendance, POST /api/attendance/checkin, POST /api/attendance/checkout
- **Face Recognition**: POST /api/face/enroll (uploads images to AI service), POST /api/face/verify
- **Reports**: GET /api/reports/attendance (with filters for date, class, user)

## User Roles Design
- **Student**:
  - Register/login via API.
  - Enroll face via API calls to AI service.
  - Check-in/check-out via API with face verification.
  - View personal attendance history via API.
  - Permissions: Access own data via Laravel policies.
- **Teacher**:
  - Login and manage assigned classes via API.
  - View attendance records for students in classes.
  - Generate and export reports.
  - Manual attendance marking.
  - Permissions: Read class data, write reports via middleware.
- **Admin**:
  - Full system access via API.
  - CRUD operations on users, classes, schedules.
  - View analytics and configure settings.
  - Permissions: Full access via admin middleware.

Role enforcement via Laravel middleware and policies.

## Feature Specifications

### User Authentication
- **Methods**: Email/password, biometric (handled by Flutter, verified via API).
- **Registration**: Self-registration for students/teachers; admin-created for admins.
- **Password Policy**: Minimum 8 characters, mixed case, numbers.
- **Multi-Factor Authentication**: Optional via Laravel packages.
- **Session Management**: JWT tokens with configurable expiration.
- **Forgot Password**: Email-based reset via Laravel.
- **Security**: Rate limiting, encrypted storage.

### Attendance Tracking
- **Check-in/Check-out**: Button-triggered, captures timestamp, GPS location, face image.
- **Validation**: Geofencing validation in Laravel, schedule-based time windows.
- **Data Fields**: User ID, date, check-in/out times, location coordinates, verification status.
- **Offline Support**: Local caching in Flutter with sync to API on connectivity.
- **Notifications**: Push notifications via Firebase (or similar) integrated with Laravel.
- **Manual Override**: Teachers can mark attendance via API.

### AI-Based Recognition
- **Face Enrollment**: Capture 5-10 images during registration, upload to AI service via Laravel API to build template.
- **Verification Process**: Send image to Laravel API → Laravel calls external AI service → Returns confidence score → Verify against 95% threshold.
- **Privacy**: Images processed externally, not stored locally or in DB.
- **Fallback**: PIN code or teacher approval if AI fails.
- **Performance**: API calls optimized, <3s processing time depending on service.

### Reporting
- **Dashboards**: Teacher view (class overview), Admin view (system metrics) via API data.
- **Filters**: By date range, class, student, attendance status.
- **Analytics**: Attendance rates, trends, absentee patterns calculated in Laravel.
- **Export**: PDF/CSV generated by Laravel and downloaded via API.
- **Real-Time Updates**: Polling or WebSocket for live data.

## Scalability Considerations
- Laravel with Redis caching for performance.
- Database indexing and query optimization.
- Horizontal scaling with load balancers (e.g., Nginx).
- Database replication for read/write separation.
- CDN for static assets.
- Auto-scaling server instances based on load.

## Database Schema

### Entity-Relationship Diagram
```mermaid
erDiagram
    USERS ||--o{ CLASSES : teaches
    USERS ||--o{ ATTENDANCE_RECORDS : attends
    USERS ||--o{ FACE_DATA : has
    USERS ||--o{ REPORTS : generates
    SUBJECTS ||--o{ CLASSES : taught_in
    CLASSES ||--o{ SCHEDULES : has
    SCHEDULES ||--o{ ATTENDANCE_RECORDS : for
```

### Tables

#### users (extended from default Laravel)
- id (bigint, primary key, auto_increment)
- name (varchar(255))
- email (varchar(255), unique)
- email_verified_at (timestamp, nullable)
- password (varchar(255))
- role (enum: 'student', 'teacher', 'admin')
- phone (varchar(20), nullable)
- remember_token (varchar(100), nullable)
- created_at (timestamp)
- updated_at (timestamp)
- Indexes: email (unique), role

#### subjects
- id (bigint, primary key, auto_increment)
- name (varchar(255))
- description (text, nullable)
- created_at (timestamp)
- updated_at (timestamp)
- Indexes: name

#### classes
- id (bigint, primary key, auto_increment)
- name (varchar(255))
- teacher_id (bigint, foreign key to users.id)
- subject_id (bigint, foreign key to subjects.id)
- academic_year (varchar(10), e.g., '2023-2024')
- semester (enum: '1', '2')
- created_at (timestamp)
- updated_at (timestamp)
- Indexes: teacher_id, subject_id, academic_year

#### schedules
- id (bigint, primary key, auto_increment)
- class_id (bigint, foreign key to classes.id)
- day_of_week (enum: 'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday')
- start_time (time)
- end_time (time)
- location (varchar(255), e.g., room number)
- created_at (timestamp)
- updated_at (timestamp)
- Indexes: class_id, day_of_week

#### attendance_records
- id (bigint, primary key, auto_increment)
- user_id (bigint, foreign key to users.id)
- schedule_id (bigint, foreign key to schedules.id)
- date (date)
- check_in_time (datetime, nullable)
- check_out_time (datetime, nullable)
- location_lat (decimal(10,8), nullable)
- location_lng (decimal(11,8), nullable)
- face_verified (boolean, default false)
- status (enum: 'present', 'late', 'absent', 'excused')
- notes (text, nullable)
- created_at (timestamp)
- updated_at (timestamp)
- Indexes: user_id, schedule_id, date, status
- Unique: user_id, schedule_id, date (composite)

#### face_data
- id (bigint, primary key, auto_increment)
- user_id (bigint, foreign key to users.id)
- face_id (varchar(255), from AI service)
- enrolled_at (timestamp)
- updated_at (timestamp)
- Indexes: user_id, face_id (unique per user)

#### reports
- id (bigint, primary key, auto_increment)
- type (enum: 'attendance_summary', 'student_report', 'class_report')
- generated_by (bigint, foreign key to users.id)
- parameters (json, for filters like date_range, class_id)
- file_path (varchar(255), nullable, for stored reports)
- created_at (timestamp)
- Indexes: generated_by, type

### Relationships
- users.role determines access (students attend, teachers teach classes, admins manage all)
- classes link teachers and subjects
- schedules define when classes occur
- attendance_records track student presence per schedule
- face_data stores AI service identifiers for recognition
- reports store generated report metadata

### Indexes and Performance
- Foreign key indexes for joins
- Composite index on attendance_records for queries by user, schedule, date
- Date index on attendance_records for range queries
- Role index on users for filtering

## Security Considerations
- **Data Encryption**: HTTPS/TLS for all API communications, encrypted DB connections.
- **Access Control**: Laravel middleware enforces role-based permissions.
- **Authentication Security**: Sanctum tokens with secure management.
- **Privacy Compliance**: GDPR/CCPA compliant, user consent for face data processing.
- **Auditing**: Logs for API access and changes.
- **Vulnerability Management**: Regular Laravel updates, security audits.
- **AI Service Security**: Secure API keys, encrypted data transmission to external services.