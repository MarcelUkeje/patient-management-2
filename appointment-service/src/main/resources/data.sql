-- Create cached_patient table if it doesn't exist
CREATE TABLE IF NOT EXISTS cached_patient (
                                              id UUID PRIMARY KEY,
                                              full_name TEXT,
                                              email TEXT,
                                              updated_at TIMESTAMP
);

-- Create appointment table if it doesn't exist
CREATE TABLE IF NOT EXISTS appointment (
                                           id UUID PRIMARY KEY,
                                           patient_id UUID,
                                           start_time TIMESTAMP,
                                           end_time TIMESTAMP,
                                           reason TEXT,
                                           version BIGINT DEFAULT 0 NOT NULL
);

-- Insert cached patients if not already present
INSERT INTO cached_patient (id, full_name, email, updated_at) VALUES
('123e4567-e89b-12d3-a456-426614174000', 'John Doe', 'john.doe@example.com', '2025-01-01 00:00:00'),
('123e4567-e89b-12d3-a456-426614174001', 'Jane Smith', 'jane.smith@example.com', '2025-01-01 00:00:00'),
('123e4567-e89b-12d3-a456-426614174002', 'Alice Johnson', 'alice.johnson@example.com', '2025-01-01 00:00:00'),
('123e4567-e89b-12d3-a456-426614174003', 'Bob Brown', 'bob.brown@example.com', '2025-01-01 00:00:00'),
('123e4567-e89b-12d3-a456-426614174004', 'Emily Davis', 'emily.davis@example.com', '2025-01-01 00:00:00')
ON CONFLICT (id) DO NOTHING;

-- Insert appointments from Jan 2025 to Aug 2026
INSERT INTO appointment (id, patient_id, start_time, end_time, reason, version) VALUES
-- 2025
('a1010000-0000-0000-0000-000000000001', '123e4567-e89b-12d3-a456-426614174000', '2025-01-15 09:00:00', '2025-01-15 09:30:00', 'Routine General Checkup', 0),
('a1020000-0000-0000-0000-000000000002', '123e4567-e89b-12d3-a456-426614174001', '2025-02-14 11:00:00', '2025-02-14 11:45:00', 'Cardiology Screening', 0),
('a1030000-0000-0000-0000-000000000003', '123e4567-e89b-12d3-a456-426614174002', '2025-03-10 14:00:00', '2025-03-10 14:30:00', 'Dental Hygiene Exam', 0),
('a1040000-0000-0000-0000-000000000004', '123e4567-e89b-12d3-a456-426614174003', '2025-04-18 10:30:00', '2025-04-18 11:15:00', 'Allergy Consultation', 0),
('11111111-1111-1111-1111-111111111111', '123e4567-e89b-12d3-a456-426614174000', '2025-05-20 10:00:00', '2025-05-20 10:30:00', 'Initial Consultation', 0),
('22222222-2222-2222-2222-222222222222', '123e4567-e89b-12d3-a456-426614174000', '2025-05-21 14:00:00', '2025-05-21 14:45:00', 'Follow-up Appointment', 0),
('a1060000-0000-0000-0000-000000000006', '123e4567-e89b-12d3-a456-426614174004', '2025-06-12 15:00:00', '2025-06-12 15:45:00', 'Dermatology Review', 0),
('a1070000-0000-0000-0000-000000000007', '123e4567-e89b-12d3-a456-426614174000', '2025-07-22 09:30:00', '2025-07-22 10:00:00', 'Blood Pressure Monitoring', 0),
('a1080000-0000-0000-0000-000000000008', '123e4567-e89b-12d3-a456-426614174001', '2025-08-19 13:00:00', '2025-08-19 13:30:00', 'Orthopedic Follow-up', 0),
('a1090000-0000-0000-0000-000000000009', '123e4567-e89b-12d3-a456-426614174002', '2025-09-08 10:00:00', '2025-09-08 10:45:00', 'Neurology Assessment', 0),
('a1100000-0000-0000-0000-000000000010', '123e4567-e89b-12d3-a456-426614174003', '2025-10-16 11:30:00', '2025-10-16 12:00:00', 'Vision & Eye Checkup', 0),
('a1110000-0000-0000-0000-000000000011', '123e4567-e89b-12d3-a456-426614174004', '2025-11-20 14:30:00', '2025-11-20 15:15:00', 'Physiotherapy Session', 0),
('a1120000-0000-0000-0000-000000000012', '123e4567-e89b-12d3-a456-426614174000', '2025-12-15 09:00:00', '2025-12-15 09:30:00', 'Endocrinology Follow-up', 0),

-- 2026
('a2010000-0000-0000-0000-000000000001', '123e4567-e89b-12d3-a456-426614174001', '2026-01-14 10:00:00', '2026-01-14 10:30:00', 'Annual Health Physical', 0),
('a2020000-0000-0000-0000-000000000002', '123e4567-e89b-12d3-a456-426614174002', '2026-02-18 11:15:00', '2026-02-18 12:00:00', 'Vaccination & Immunity Review', 0),
('a2030000-0000-0000-0000-000000000003', '123e4567-e89b-12d3-a456-426614174003', '2026-03-24 14:00:00', '2026-03-24 14:30:00', 'Dietary & Nutrition Plan', 0),
('a2040000-0000-0000-0000-000000000004', '123e4567-e89b-12d3-a456-426614174004', '2026-04-10 09:30:00', '2026-04-10 10:15:00', 'Comprehensive Blood Panel', 0),
('a2050000-0000-0000-0000-000000000005', '123e4567-e89b-12d3-a456-426614174000', '2026-05-19 15:00:00', '2026-05-19 15:30:00', 'Cardiovascular Stress Test', 0),
('a2060000-0000-0000-0000-000000000006', '123e4567-e89b-12d3-a456-426614174001', '2026-06-23 10:30:00', '2026-06-23 11:15:00', 'Pediatric / Family Health', 0),
('a2070000-0000-0000-0000-000000000007', '123e4567-e89b-12d3-a456-426614174002', '2026-07-15 13:30:00', '2026-07-15 14:00:00', 'Post-Surgery Evaluation', 0),
('a2080000-0000-0000-0000-000000000008', '123e4567-e89b-12d3-a456-426614174003', '2026-08-20 10:00:00', '2026-08-20 10:45:00', 'Pulmonology & Respiratory Check', 0)
ON CONFLICT (id) DO NOTHING;

-- Drop the constraint if it exists (works only if it exists)
ALTER TABLE appointment DROP CONSTRAINT IF EXISTS appointment_unique_patient_start;

-- Re-add the constraint
ALTER TABLE appointment ADD CONSTRAINT appointment_unique_patient_start UNIQUE (patient_id, start_time);
