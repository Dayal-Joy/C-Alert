    -- Re-create the reports table from scratch to ensure schema matches
    DROP TABLE IF EXISTS public.reports CASCADE;

    -- Sequence for Case Numbers
    CREATE SEQUENCE IF NOT EXISTS case_number_seq START 1;

    CREATE TABLE public.reports (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        case_number text,
        description text,
        image_path text,
        timestamp timestamptz,
        latitude double precision,
        longitude double precision,
        authenticity_score double precision,
        ai_label text,
        ai_confidence double precision,
        is_anonymous boolean DEFAULT false,
        reporter_name text,
        reporter_contact text,
        status text DEFAULT 'pending',
        group_id uuid,
        created_at timestamptz DEFAULT now()
    );

    -- Enable Row Level Security (RLS)
    ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;

    -- GRANT Permissions for Public/Anonymous access (CRITICAL for unauthenticated inserts)
    GRANT USAGE ON SCHEMA public TO anon, authenticated;
    GRANT ALL ON TABLE public.reports TO anon, authenticated;
    GRANT USAGE, SELECT ON SEQUENCE case_number_seq TO anon, authenticated;
    GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated; -- Catch-all for other sequences

    -- 1. Read Policy (Allow everyone to read)
    DROP POLICY IF EXISTS "Enable read access for all users" ON public.reports;
    CREATE POLICY "Enable read access for all users" ON public.reports
    FOR SELECT USING (true);

    -- 2. Insert Policy (Allow everyone to insert)
    DROP POLICY IF EXISTS "Enable insert access for all users" ON public.reports;
    CREATE POLICY "Enable insert access for all users" ON public.reports
    FOR INSERT WITH CHECK (true);

    -- 3. Update Policy (Allow everyone to update)
    DROP POLICY IF EXISTS "Enable update for all users" ON public.reports;
    CREATE POLICY "Enable update for all users" ON public.reports
    FOR UPDATE USING (true);


    -- MOCK DATA INSERTION

    -- Mock Data for Thrissur (Centered around: 10.530345, 76.214729)
    INSERT INTO public.reports (
        case_number, description, image_path, timestamp, 
        latitude, longitude, authenticity_score, ai_label, ai_confidence, is_anonymous, status
    )
    VALUES 
    ('CASE-0001', 'Illegal dumping of waste near Swaraj Round', 'assets/mock/trash1.jpg', NOW() - INTERVAL '2 hours', 10.527641, 76.214435, 0.95, 'Real', 0.98, false, 'pending'),
    ('CASE-0002', 'Traffic violation, running red light at Naduvilal', 'assets/mock/traffic1.jpg', NOW() - INTERVAL '1 day', 10.530345, 76.214729, 0.88, 'Real', 0.90, true, 'verified'),
    ('CASE-0003', 'Suspicious activity reporting near Vadakkunnathan', 'assets/mock/suspicious.jpg', NOW() - INTERVAL '3 hours', 10.532000, 76.216000, 0.75, 'Real', 0.85, true, 'pending'),
    ('CASE-0004', 'Pothole causing accidents on MG Road', 'assets/mock/pothole.jpg', NOW() - INTERVAL '5 hours', 10.528500, 76.213500, 0.92, 'Real', 0.95, false, 'verified'),
    ('CASE-0005', 'Noise pollution complaint', '', NOW() - INTERVAL '30 minutes', 10.531500, 76.212000, 0.60, NULL, NULL, true, 'pending'),
    ('CASE-0006', 'Vandalism in public park', 'assets/mock/vandalism.jpg', NOW() - INTERVAL '2 days', 10.529000, 76.215500, 0.98, 'Real', 0.99, false, 'closed'),
    ('CASE-0007', 'Theft attempt reported', '', NOW() - INTERVAL '4 hours', 10.526500, 76.217000, 0.85, NULL, NULL, true, 'pending');

    -- Mock Data for Kozhikode (Centered around: 11.258753, 75.780411)
    INSERT INTO public.reports (
        case_number, description, image_path, timestamp, 
        latitude, longitude, authenticity_score, ai_label, ai_confidence, is_anonymous, status
    )
    VALUES 
    ('CASE-0008', 'Illegal parking blocking Kozhikode Beach Road', 'assets/mock/parking1.jpg', NOW() - INTERVAL '1 hour', 11.259000, 75.781000, 0.90, 'Real', 0.92, false, 'verified'),
    ('CASE-0009', 'Littering at Mananchira Square', 'assets/mock/trash2.jpg', NOW() - INTERVAL '4 hours', 11.258500, 75.779500, 0.85, 'Real', 0.88, true, 'pending'),
    ('CASE-0010', 'Heavy congestion due to illegal stall at SM Street', '', NOW() - INTERVAL '2 hours', 11.257000, 75.780000, 0.95, NULL, NULL, false, 'verified'),
    ('CASE-0011', 'KSRTC Stand public nuisance complaint', '', NOW() - INTERVAL '6 hours', 11.260000, 75.782000, 0.70, NULL, NULL, true, 'pending'),
    ('CASE-0012', 'Damaged streetlight near Railway Station', 'assets/mock/light.jpg', NOW() - INTERVAL '12 hours', 11.258000, 75.778000, 0.80, 'Real', 0.82, false, 'closed'),
    ('CASE-0013', 'Large pothole appearing on Mavoor Road', 'assets/mock/pothole2.jpg', NOW() - INTERVAL '1 day', 11.259500, 75.781500, 0.92, 'Real', 0.94, true, 'verified'),
    ('CASE-0014', 'Industrial waste dumping at South Beach', 'assets/mock/toxic.jpg', NOW() - INTERVAL '30 minutes', 11.256000, 75.779000, 0.99, 'Real', 0.99, false, 'pending'),
    ('CASE-0015', 'Loud noise disturbance late night', '', NOW() - INTERVAL '2 days', 11.257500, 75.782500, 0.65, NULL, NULL, true, 'closed'),
    ('CASE-0016', 'Illegal advertising hoarding danger', 'assets/mock/hoarding.jpg', NOW() - INTERVAL '5 hours', 11.261000, 75.780500, 0.88, 'Real', 0.90, false, 'pending'),
    ('CASE-0017', 'Suspicious gathering near Focus Mall', '', NOW() - INTERVAL '3 hours', 11.255000, 75.777000, 0.50, NULL, NULL, true, 'pending');

    -- Mock Data for Tirur (Centered around: 10.9990, 75.9918)
    INSERT INTO public.reports (
        case_number, description, image_path, timestamp, 
        latitude, longitude, authenticity_score, ai_label, ai_confidence, is_anonymous, status
    )
    VALUES 
    ('CASE-0020', 'Massive pile of plastic waste dumped near the bus stop.', 'assets/mock/dumping_tirur.jpg', NOW() - INTERVAL '2 hours', 10.999000, 75.991800, 0.95, 'Real', 0.98, false, 'pending'),
    ('CASE-0021', 'Reckless driving and illegal parking blocking the junction.', 'assets/mock/traffic_tirur.jpg', NOW() - INTERVAL '45 minutes', 10.999500, 75.992200, 0.89, 'Real', 0.92, true, 'verified'),
    ('CASE-0022', 'Loud unauthorized use of loudspeakers late at night.', '', NOW() - INTERVAL '1 day', 10.998500, 75.991400, 0.75, NULL, NULL, true, 'pending'),
    ('CASE-0023', 'Bus shelter glass panel smashed and graffitied.', 'assets/mock/vandalism_tirur.jpg', NOW() - INTERVAL '3 days', 10.999300, 75.991200, 0.98, 'Real', 0.99, false, 'closed'),
    ('CASE-0024', 'Group of individuals loitering suspiciously behind the market complex.', '', NOW() - INTERVAL '30 minutes', 10.998600, 75.992400, 0.65, NULL, NULL, true, 'verified');
