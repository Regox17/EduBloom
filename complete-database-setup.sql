-- Complete Database Setup Script
-- This script creates all necessary tables and fixes common issues

-- Enable UUID extension if not already enabled
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Create student_profiles table
CREATE TABLE IF NOT EXISTS public.student_profiles (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  level INTEGER DEFAULT 1,
  total_study_time INTEGER DEFAULT 0,
  current_streak INTEGER DEFAULT 0,
  longest_streak INTEGER DEFAULT 0,
  achievements_count INTEGER DEFAULT 0,
  preferred_difficulty TEXT DEFAULT 'beginner' CHECK (preferred_difficulty IN ('beginner', 'intermediate', 'advanced')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable RLS for student_profiles
ALTER TABLE public.student_profiles ENABLE ROW LEVEL SECURITY;

-- Create RLS policies for student_profiles
DROP POLICY IF EXISTS "Student profiles are viewable by owner" ON public.student_profiles;
CREATE POLICY "Student profiles are viewable by owner" ON public.student_profiles FOR SELECT USING (user_id = auth.uid());

DROP POLICY IF EXISTS "Student profiles are insertable by owner" ON public.student_profiles;
CREATE POLICY "Student profiles are insertable by owner" ON public.student_profiles FOR INSERT WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS "Student profiles are updatable by owner" ON public.student_profiles;
CREATE POLICY "Student profiles are updatable by owner" ON public.student_profiles FOR UPDATE USING (user_id = auth.uid());

-- Create or replace the update_updated_at_column function
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Create trigger for updated_at
DROP TRIGGER IF EXISTS update_student_profiles_updated_at ON public.student_profiles;
CREATE TRIGGER update_student_profiles_updated_at BEFORE UPDATE ON public.student_profiles FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Create subjects table
CREATE TABLE IF NOT EXISTS public.subjects (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  icon TEXT,
  difficulty_level TEXT DEFAULT 'beginner' CHECK (difficulty_level IN ('beginner', 'intermediate', 'advanced')),
  total_units INTEGER DEFAULT 0,
  estimated_hours INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Add missing columns if they don't exist
ALTER TABLE public.subjects ADD COLUMN IF NOT EXISTS difficulty_level TEXT DEFAULT 'beginner' CHECK (difficulty_level IN ('beginner', 'intermediate', 'advanced'));
ALTER TABLE public.subjects ADD COLUMN IF NOT EXISTS total_units INTEGER DEFAULT 0;
ALTER TABLE public.subjects ADD COLUMN IF NOT EXISTS estimated_hours INTEGER DEFAULT 0;
ALTER TABLE public.subjects ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW();

-- Create subject units table
CREATE TABLE IF NOT EXISTS public.subject_units (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  subject_id UUID REFERENCES public.subjects(id) ON DELETE CASCADE NOT NULL,
  unit_number INTEGER NOT NULL,
  unit_name TEXT NOT NULL,
  description TEXT,
  learning_objectives TEXT[],
  prerequisites TEXT[],
  estimated_duration_minutes INTEGER DEFAULT 60,
  difficulty_level TEXT DEFAULT 'beginner' CHECK (difficulty_level IN ('beginner', 'intermediate', 'advanced')),
  unit_type TEXT DEFAULT 'lesson' CHECK (unit_type IN ('lesson', 'practice', 'assessment', 'project', 'review')),
  is_optional BOOLEAN DEFAULT false,
  order_index INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(subject_id, unit_number)
);

-- Add missing columns to subject_units if they don't exist
ALTER TABLE public.subject_units ADD COLUMN IF NOT EXISTS unit_name TEXT;
ALTER TABLE public.subject_units ADD COLUMN IF NOT EXISTS title TEXT;
ALTER TABLE public.subject_units ADD COLUMN IF NOT EXISTS description TEXT;
ALTER TABLE public.subject_units ADD COLUMN IF NOT EXISTS learning_objectives TEXT[];
ALTER TABLE public.subject_units ADD COLUMN IF NOT EXISTS prerequisites TEXT[];
ALTER TABLE public.subject_units ADD COLUMN IF NOT EXISTS estimated_duration_minutes INTEGER DEFAULT 60;
ALTER TABLE public.subject_units ADD COLUMN IF NOT EXISTS difficulty_level TEXT DEFAULT 'beginner' CHECK (difficulty_level IN ('beginner', 'intermediate', 'advanced'));
ALTER TABLE public.subject_units ADD COLUMN IF NOT EXISTS unit_type TEXT DEFAULT 'lesson' CHECK (unit_type IN ('lesson', 'practice', 'assessment', 'project', 'review'));
ALTER TABLE public.subject_units ADD COLUMN IF NOT EXISTS is_optional BOOLEAN DEFAULT false;
ALTER TABLE public.subject_units ADD COLUMN IF NOT EXISTS order_index INTEGER DEFAULT 0;
ALTER TABLE public.subject_units ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW();

-- Update existing records to set unit_name if it's null
UPDATE public.subject_units 
SET unit_name = 'Unit ' || unit_number::text 
WHERE unit_name IS NULL;

-- Update existing records to set title from unit_name
UPDATE public.subject_units 
SET title = unit_name 
WHERE title IS NULL;

-- Make unit_name NOT NULL after updating existing records
ALTER TABLE public.subject_units ALTER COLUMN unit_name SET NOT NULL;

-- Make title NOT NULL after updating existing records
ALTER TABLE public.subject_units ALTER COLUMN title SET NOT NULL;

-- Ensure unique constraint exists
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'subjects_name_key') THEN
        ALTER TABLE public.subjects ADD CONSTRAINT subjects_name_key UNIQUE (name);
    END IF;
END $$;

DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'subject_units_subject_id_unit_number_key') THEN
        ALTER TABLE public.subject_units ADD CONSTRAINT subject_units_subject_id_unit_number_key UNIQUE (subject_id, unit_number);
    END IF;
END $$;


-- Update existing records to set order_index based on unit_number
UPDATE public.subject_units 
SET order_index = unit_number 
WHERE order_index = 0 OR order_index IS NULL;

-- Create unit resources table
CREATE TABLE IF NOT EXISTS public.unit_resources (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  unit_id UUID REFERENCES public.subject_units(id) ON DELETE CASCADE NOT NULL,
  resource_type TEXT NOT NULL CHECK (resource_type IN ('video', 'reading', 'exercise', 'quiz', 'assignment', 'project', 'discussion', 'simulation')),
  title TEXT NOT NULL,
  description TEXT,
  content TEXT,
  url TEXT,
  duration_minutes INTEGER DEFAULT 0,
  difficulty_level TEXT DEFAULT 'beginner',
  is_required BOOLEAN DEFAULT true,
  order_index INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_subject_units_subject_id ON public.subject_units(subject_id);
CREATE INDEX IF NOT EXISTS idx_subject_units_order ON public.subject_units(subject_id, order_index);
CREATE INDEX IF NOT EXISTS idx_unit_resources_unit_id ON public.unit_resources(unit_id);

-- Enable RLS
ALTER TABLE public.subjects ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subject_units ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.unit_resources ENABLE ROW LEVEL SECURITY;

-- Create RLS policies
DROP POLICY IF EXISTS "Subjects are viewable by everyone" ON public.subjects;
CREATE POLICY "Subjects are viewable by everyone" ON public.subjects FOR SELECT USING (true);

DROP POLICY IF EXISTS "Subject units are viewable by everyone" ON public.subject_units;
CREATE POLICY "Subject units are viewable by everyone" ON public.subject_units FOR SELECT USING (true);

DROP POLICY IF EXISTS "Unit resources are viewable by everyone" ON public.unit_resources;
CREATE POLICY "Unit resources are viewable by everyone" ON public.unit_resources FOR SELECT USING (true);

-- Create triggers for updated_at
DROP TRIGGER IF EXISTS update_subjects_updated_at ON public.subjects;
CREATE TRIGGER update_subjects_updated_at BEFORE UPDATE ON public.subjects FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_subject_units_updated_at ON public.subject_units;
CREATE TRIGGER update_subject_units_updated_at BEFORE UPDATE ON public.subject_units FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Insert sample subjects data
INSERT INTO public.subjects (id, name, description, icon, difficulty_level, total_units, estimated_hours) VALUES
('550e8400-e29b-41d4-a716-446655440001', 'Mathematics', 'Master algebra, geometry, calculus, and statistics', '🔢', 'beginner', 15, 120),
('550e8400-e29b-41d4-a716-446655440002', 'Science', 'Explore physics, chemistry, biology, and earth science', '🔬', 'intermediate', 18, 150),
('550e8400-e29b-41d4-a716-446655440003', 'Literature', 'Dive into classic and modern literature, poetry, and writing', '📚', 'beginner', 12, 90),
('550e8400-e29b-41d4-a716-446655440004', 'History', 'Journey through world history, civilizations, and cultures', '🏛️', 'intermediate', 16, 120),
('550e8400-e29b-41d4-a716-446655440005', 'Language Arts', 'Improve grammar, vocabulary, reading comprehension, and writing', '✍️', 'beginner', 10, 75),
('550e8400-e29b-41d4-a716-446655440006', 'Computer Science', 'Learn programming, algorithms, and computer fundamentals', '💻', 'advanced', 20, 160),
('550e8400-e29b-41d4-a716-446655440007', 'Art & Design', 'Explore visual arts, digital design, and creative expression', '🎨', 'beginner', 14, 105),
('550e8400-e29b-41d4-a716-446655440008', 'Music', 'Learn music theory, composition, and instrument playing', '🎵', 'intermediate', 16, 120),
('550e8400-e29b-41d4-a716-446655440009', 'Geography', 'Discover world geography, cultures, and environmental science', '🌍', 'beginner', 11, 80),
('550e8400-e29b-41d4-a716-446655440010', 'Psychology', 'Understand human behavior, cognition, and mental processes', '🧠', 'intermediate', 13, 100),
('550e8400-e29b-41d4-a716-446655440011', 'Economics', 'Learn about markets, finance, and economic principles', '💰', 'advanced', 17, 130),
('550e8400-e29b-41d4-a716-446655440012', 'Philosophy', 'Explore fundamental questions about existence and knowledge', '🤔', 'advanced', 15, 110),
('550e8400-e29b-41d4-a716-446655440013', 'Foreign Languages', 'Master Spanish, French, German, and other world languages', '🗣️', 'beginner', 22, 165),
('550e8400-e29b-41d4-a716-446655440014', 'Environmental Science', 'Study climate change, sustainability, and conservation', '🌱', 'intermediate', 12, 90),
('550e8400-e29b-41d4-a716-446655440015', 'Business Studies', 'Learn entrepreneurship, management, and business strategy', '💼', 'intermediate', 19, 140),
('550e8400-e29b-41d4-a716-446655440016', 'Health & Fitness', 'Understand nutrition, exercise science, and wellness', '💪', 'beginner', 9, 65),
('550e8400-e29b-41d4-a716-446655440017', 'Astronomy', 'Explore the universe, stars, planets, and space science', '🌟', 'intermediate', 14, 105),
('550e8400-e29b-41d4-a716-446655440018', 'Civics & Government', 'Learn about political systems, citizenship, and democracy', '🏛️', 'beginner', 10, 75),
('550e8400-e29b-41d4-a716-446655440019', 'Physics', 'Understand the fundamental laws of physics', '⚛️', 'beginner', 0, 0),
('550e8400-e29b-41d4-a716-446655440020', 'Chemistry', 'Discover the building blocks of matter', '🧪', 'beginner', 0, 0),
('550e8400-e29b-41d4-a716-446655440021', 'Biology', 'Study living organisms and life processes', '🌱', 'beginner', 0, 0)
ON CONFLICT (name) DO UPDATE SET
  description = EXCLUDED.description,
  icon = EXCLUDED.icon,
  difficulty_level = EXCLUDED.difficulty_level,
  total_units = EXCLUDED.total_units,
  estimated_hours = EXCLUDED.estimated_hours,
  updated_at = NOW();

-- Create practice tests table
CREATE TABLE IF NOT EXISTS public.practice_tests (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  subject_id UUID REFERENCES public.subjects(id) ON DELETE CASCADE NOT NULL,
  unit_id UUID REFERENCES public.subject_units(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT,
  difficulty_level TEXT DEFAULT 'beginner' CHECK (difficulty_level IN ('beginner', 'intermediate', 'advanced')),
  total_questions INTEGER DEFAULT 5,
  time_limit_minutes INTEGER DEFAULT 30,
  passing_score INTEGER DEFAULT 70,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(subject_id, title)
);

-- Create test questions table
CREATE TABLE IF NOT EXISTS public.test_questions (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  test_id UUID REFERENCES public.practice_tests(id) ON DELETE CASCADE NOT NULL,
  question_text TEXT NOT NULL,
  question_type TEXT DEFAULT 'multiple_choice' CHECK (question_type IN ('multiple_choice', 'true_false', 'fill_blank', 'short_answer')),
  options JSONB, -- For multiple choice: {"A": "option1", "B": "option2", "C": "option3", "D": "option4"}
  correct_answer TEXT NOT NULL,
  explanation TEXT,
  points INTEGER DEFAULT 1,
  order_index INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for new tables
CREATE INDEX IF NOT EXISTS idx_practice_tests_subject_id ON public.practice_tests(subject_id);
CREATE INDEX IF NOT EXISTS idx_practice_tests_unit_id ON public.practice_tests(unit_id);
CREATE INDEX IF NOT EXISTS idx_test_questions_test_id ON public.test_questions(test_id);

-- Enable RLS for new tables
ALTER TABLE public.practice_tests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.test_questions ENABLE ROW LEVEL SECURITY;

-- Create RLS policies for new tables
DROP POLICY IF EXISTS "Practice tests are viewable by everyone" ON public.practice_tests;
CREATE POLICY "Practice tests are viewable by everyone" ON public.practice_tests FOR SELECT USING (true);

DROP POLICY IF EXISTS "Test questions are viewable by everyone" ON public.test_questions;
CREATE POLICY "Test questions are viewable by everyone" ON public.test_questions FOR SELECT USING (true);

-- Create test sessions table
CREATE TABLE IF NOT EXISTS public.test_sessions (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  student_id UUID REFERENCES public.student_profiles(id) ON DELETE CASCADE NOT NULL,
  test_id UUID REFERENCES public.practice_tests(id) ON DELETE CASCADE NOT NULL,
  started_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  completed_at TIMESTAMP WITH TIME ZONE,
  score INTEGER,
  total_questions INTEGER NOT NULL,
  correct_answers INTEGER DEFAULT 0,
  time_spent_minutes INTEGER DEFAULT 0,
  answers JSONB DEFAULT '{}',
  is_completed BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for test sessions
CREATE INDEX IF NOT EXISTS idx_test_sessions_student_id ON public.test_sessions(student_id);
CREATE INDEX IF NOT EXISTS idx_test_sessions_test_id ON public.test_sessions(test_id);
CREATE INDEX IF NOT EXISTS idx_test_sessions_completed ON public.test_sessions(is_completed);

-- Enable RLS for test sessions
ALTER TABLE public.test_sessions ENABLE ROW LEVEL SECURITY;

-- Create RLS policies for test sessions
DROP POLICY IF EXISTS "Test sessions are viewable by student" ON public.test_sessions;
CREATE POLICY "Test sessions are viewable by student" ON public.test_sessions FOR SELECT USING (student_id = auth.uid());

DROP POLICY IF EXISTS "Test sessions are insertable by student" ON public.test_sessions;
CREATE POLICY "Test sessions are insertable by student" ON public.test_sessions FOR INSERT WITH CHECK (student_id = auth.uid());

DROP POLICY IF EXISTS "Test sessions are updatable by student" ON public.test_sessions;
CREATE POLICY "Test sessions are updatable by student" ON public.test_sessions FOR UPDATE USING (student_id = auth.uid());

-- Create triggers for updated_at
DROP TRIGGER IF EXISTS update_practice_tests_updated_at ON public.practice_tests;
CREATE TRIGGER update_practice_tests_updated_at BEFORE UPDATE ON public.practice_tests FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_test_sessions_updated_at ON public.test_sessions;
CREATE TRIGGER update_test_sessions_updated_at BEFORE UPDATE ON public.test_sessions FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Create AI quiz sessions table
CREATE TABLE IF NOT EXISTS public.ai_quiz_sessions (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  student_id UUID REFERENCES public.student_profiles(id) ON DELETE CASCADE NOT NULL,
  subject_id UUID REFERENCES public.subjects(id) ON DELETE CASCADE NOT NULL,
  questions JSONB NOT NULL,
  current_question_index INTEGER DEFAULT 0,
  answers JSONB DEFAULT '{}',
  started_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  completed_at TIMESTAMP WITH TIME ZONE,
  score INTEGER,
  time_spent_minutes INTEGER DEFAULT 0,
  is_completed BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create AI quiz questions table
CREATE TABLE IF NOT EXISTS public.ai_quiz_questions (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  subject_id UUID REFERENCES public.subjects(id) ON DELETE CASCADE NOT NULL,
  question_text TEXT NOT NULL,
  question_type TEXT DEFAULT 'multiple_choice' CHECK (question_type IN ('multiple_choice', 'true_false', 'fill_blank')),
  options JSONB,
  correct_answer TEXT NOT NULL,
  explanation TEXT,
  difficulty_level TEXT DEFAULT 'beginner' CHECK (difficulty_level IN ('beginner', 'intermediate', 'advanced')),
  topic TEXT,
  learning_objective TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for AI quiz sessions
CREATE INDEX IF NOT EXISTS idx_ai_quiz_sessions_student_id ON public.ai_quiz_sessions(student_id);
CREATE INDEX IF NOT EXISTS idx_ai_quiz_sessions_subject_id ON public.ai_quiz_sessions(subject_id);
CREATE INDEX IF NOT EXISTS idx_ai_quiz_sessions_completed ON public.ai_quiz_sessions(is_completed);

-- Create indexes for AI quiz questions
CREATE INDEX IF NOT EXISTS idx_ai_quiz_questions_subject_id ON public.ai_quiz_questions(subject_id);
CREATE INDEX IF NOT EXISTS idx_ai_quiz_questions_difficulty ON public.ai_quiz_questions(difficulty_level);
CREATE INDEX IF NOT EXISTS idx_ai_quiz_questions_topic ON public.ai_quiz_questions(topic);

-- Enable RLS for AI quiz sessions and questions
ALTER TABLE public.ai_quiz_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_quiz_questions ENABLE ROW LEVEL SECURITY;

-- Create RLS policies for AI quiz sessions
DROP POLICY IF EXISTS "AI quiz sessions are viewable by student" ON public.ai_quiz_sessions;
CREATE POLICY "AI quiz sessions are viewable by student" ON public.ai_quiz_sessions FOR SELECT USING (student_id = auth.uid());

-- Create RLS policies for AI quiz questions (publicly readable)
DROP POLICY IF EXISTS "AI quiz questions are publicly readable" ON public.ai_quiz_questions;
CREATE POLICY "AI quiz questions are publicly readable" ON public.ai_quiz_questions FOR SELECT USING (true);

DROP POLICY IF EXISTS "AI quiz sessions are insertable by student" ON public.ai_quiz_sessions;
CREATE POLICY "AI quiz sessions are insertable by student" ON public.ai_quiz_sessions FOR INSERT WITH CHECK (student_id = auth.uid());

DROP POLICY IF EXISTS "AI quiz sessions are updatable by student" ON public.ai_quiz_sessions;
CREATE POLICY "AI quiz sessions are updatable by student" ON public.ai_quiz_sessions FOR UPDATE USING (student_id = auth.uid());

-- Create trigger for updated_at
DROP TRIGGER IF EXISTS update_ai_quiz_sessions_updated_at ON public.ai_quiz_sessions;
CREATE TRIGGER update_ai_quiz_sessions_updated_at BEFORE UPDATE ON public.ai_quiz_sessions FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_ai_quiz_questions_updated_at ON public.ai_quiz_questions;
CREATE TRIGGER update_ai_quiz_questions_updated_at BEFORE UPDATE ON public.ai_quiz_questions FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_test_questions_updated_at ON public.test_questions;
CREATE TRIGGER update_test_questions_updated_at BEFORE UPDATE ON public.test_questions FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Insert sample units for Mathematics (Units 1-10 with detailed descriptions)
INSERT INTO public.subject_units (subject_id, unit_number, unit_name, title, description, learning_objectives, prerequisites, estimated_duration_minutes, difficulty_level, unit_type, is_optional, order_index) VALUES
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 1, 'Numbers and Operations', 'Numbers and Operations', 'Master the foundation of mathematics by understanding whole numbers, integers, and basic arithmetic operations. Learn to perform addition, subtraction, multiplication, and division with confidence.', ARRAY['Identify and classify different types of numbers', 'Perform basic arithmetic operations accurately', 'Understand number properties and relationships', 'Solve word problems involving basic operations'], ARRAY['Basic counting skills'], 90, 'beginner', 'lesson', false, 1),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 2, 'Fractions and Decimals', 'Fractions and Decimals', 'Dive deep into fractional and decimal number systems. Learn to convert between fractions and decimals, perform operations, and solve real-world problems involving these number types.', ARRAY['Convert between fractions and decimals seamlessly', 'Perform addition, subtraction, multiplication, and division with fractions', 'Solve complex word problems involving fractions and decimals', 'Understand the relationship between fractions and percentages'], ARRAY['Basic arithmetic operations'], 120, 'beginner', 'lesson', false, 2),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 3, 'Algebraic Expressions', 'Algebraic Expressions', 'Enter the world of algebra by learning to work with variables and algebraic expressions. Master the art of writing, evaluating, and simplifying algebraic expressions.', ARRAY['Write and evaluate algebraic expressions', 'Simplify expressions using order of operations', 'Solve simple linear equations', 'Apply algebraic thinking to word problems'], ARRAY['Arithmetic operations with fractions and decimals'], 100, 'intermediate', 'lesson', false, 3),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 4, 'Linear Equations', 'Linear Equations', 'Learn to solve equations with one variable and understand the relationship between equations and their graphical representations. Apply these skills to real-world scenarios.', ARRAY['Solve linear equations using various methods', 'Graph linear functions and interpret slopes', 'Apply linear equations to solve real-world problems', 'Understand the concept of slope and y-intercept'], ARRAY['Algebraic expressions and basic graphing'], 110, 'intermediate', 'lesson', false, 4),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 5, 'Geometry Basics', 'Geometry Basics', 'Explore the fundamental concepts of geometry including points, lines, angles, and basic shapes. Learn to calculate areas and perimeters of various geometric figures.', ARRAY['Identify and classify geometric shapes', 'Calculate area and perimeter of rectangles, triangles, and circles', 'Understand angle relationships and properties', 'Apply geometric concepts to solve practical problems'], ARRAY['Basic measurement and number operations'], 95, 'beginner', 'lesson', false, 5),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 6, 'Triangles and Quadrilaterals', 'Triangles and Quadrilaterals', 'Dive deeper into polygon properties, focusing on triangles and quadrilaterals. Master the Pythagorean theorem and learn to calculate missing angles and sides.', ARRAY['Classify different types of triangles and quadrilaterals', 'Apply the Pythagorean theorem to solve problems', 'Calculate missing angles and sides in polygons', 'Understand properties of special triangles and quadrilaterals'], ARRAY['Basic geometry concepts and angle measurement'], 105, 'intermediate', 'lesson', false, 6),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 7, 'Circles and 3D Shapes', 'Circles and 3D Shapes', 'Explore circular geometry and three-dimensional shapes. Learn to calculate circumference, area, volume, and surface area of various geometric solids.', ARRAY['Calculate circumference and area of circles', 'Identify and classify 3D shapes', 'Calculate volume and surface area of prisms, cylinders, and spheres', 'Apply geometric formulas to solve complex problems'], ARRAY['Basic geometry and area calculations'], 100, 'intermediate', 'lesson', false, 7),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 8, 'Data and Statistics', 'Data and Statistics', 'Learn to collect, organize, and analyze data using various statistical methods. Create and interpret graphs, and understand basic probability concepts.', ARRAY['Create and interpret various types of graphs', 'Calculate mean, median, mode, and range', 'Understand basic probability concepts', 'Analyze data sets and draw meaningful conclusions'], ARRAY['Basic arithmetic and graphing skills'], 90, 'beginner', 'lesson', false, 8),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 9, 'Functions and Graphs', 'Functions and Graphs', 'Master the concept of mathematical functions and their graphical representations. Learn to identify, graph, and analyze different types of functions.', ARRAY['Identify and define mathematical functions', 'Graph linear, quadratic, and exponential functions', 'Analyze function behavior and characteristics', 'Apply functions to model real-world situations'], ARRAY['Linear equations and basic graphing'], 120, 'intermediate', 'lesson', false, 9),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 10, 'Quadratic Equations', 'Quadratic Equations', 'Learn to solve second-degree equations and understand their graphical representations. Master factoring, completing the square, and the quadratic formula.', ARRAY['Solve quadratic equations using multiple methods', 'Graph parabolas and identify key features', 'Apply quadratic functions to real-world problems', 'Understand the relationship between equations and graphs'], ARRAY['Functions and graphs, algebraic manipulation'], 130, 'advanced', 'lesson', false, 10)
ON CONFLICT (subject_id, unit_number) DO UPDATE SET
  unit_name = EXCLUDED.unit_name,
  title = EXCLUDED.title,
  description = EXCLUDED.description,
  learning_objectives = EXCLUDED.learning_objectives,
  prerequisites = EXCLUDED.prerequisites,
  estimated_duration_minutes = EXCLUDED.estimated_duration_minutes,
  difficulty_level = EXCLUDED.difficulty_level,
  unit_type = EXCLUDED.unit_type,
  order_index = EXCLUDED.order_index,
  updated_at = NOW();

-- Insert sample units for Science (Units 1-10 with detailed descriptions)
INSERT INTO public.subject_units (subject_id, unit_number, unit_name, title, description, learning_objectives, prerequisites, estimated_duration_minutes, difficulty_level, unit_type, is_optional, order_index) VALUES
((SELECT id FROM public.subjects WHERE name = 'Science'), 1, 'Scientific Method', 'Scientific Method', 'Master the foundation of scientific inquiry by learning the systematic approach to understanding the natural world. Develop critical thinking skills through hypothesis formation, experimental design, and data analysis.', ARRAY['Formulate testable hypotheses based on observations', 'Design controlled experiments with proper variables', 'Analyze data and draw evidence-based conclusions', 'Understand the importance of peer review and replication'], ARRAY['Basic observation and critical thinking skills'], 80, 'beginner', 'lesson', false, 1),
((SELECT id FROM public.subjects WHERE name = 'Science'), 2, 'Matter and Its Properties', 'Matter and Its Properties', 'Explore the fundamental nature of matter and its various properties. Learn to classify different types of matter and understand the physical and chemical changes that occur in our world.', ARRAY['Classify matter into elements, compounds, and mixtures', 'Distinguish between physical and chemical properties', 'Explain the three states of matter and phase changes', 'Apply knowledge of matter properties to real-world scenarios'], ARRAY['Basic observation and measurement skills'], 100, 'beginner', 'lesson', false, 2),
((SELECT id FROM public.subjects WHERE name = 'Science'), 3, 'Atoms and Elements', 'Atoms and Elements', 'Dive into the microscopic world of atoms and elements. Understand atomic structure, learn about the periodic table, and discover how elements combine to form the matter around us.', ARRAY['Describe atomic structure including protons, neutrons, and electrons', 'Identify elements using the periodic table', 'Explain how atomic structure determines element properties', 'Understand the organization and trends in the periodic table'], ARRAY['Basic understanding of matter and its properties'], 110, 'intermediate', 'lesson', false, 3),
((SELECT id FROM public.subjects WHERE name = 'Science'), 4, 'Chemical Reactions', 'Chemical Reactions', 'Learn how substances interact and change through chemical reactions. Master the art of balancing chemical equations and predicting reaction outcomes.', ARRAY['Balance chemical equations accurately', 'Identify different types of chemical reactions', 'Predict products of chemical reactions', 'Apply conservation of mass to chemical processes'], ARRAY['Understanding of atoms, elements, and chemical bonding'], 120, 'intermediate', 'lesson', false, 4),
((SELECT id FROM public.subjects WHERE name = 'Science'), 5, 'Forces and Motion', 'Forces and Motion', 'Discover the fundamental principles that govern how objects move. Learn about Newton''s laws of motion and apply them to understand everyday phenomena.', ARRAY['Apply Newton''s three laws of motion to real situations', 'Calculate force, mass, and acceleration relationships', 'Understand concepts of momentum and energy', 'Analyze motion in one and two dimensions'], ARRAY['Basic mathematics and measurement skills'], 100, 'intermediate', 'lesson', false, 5),
((SELECT id FROM public.subjects WHERE name = 'Science'), 6, 'Energy and Work', 'Energy and Work', 'Explore the relationship between energy and work in physical systems. Learn about different forms of energy and the principle of energy conservation.', ARRAY['Distinguish between different forms of energy', 'Calculate work done by forces', 'Apply the law of conservation of energy', 'Understand the relationship between work and power'], ARRAY['Understanding of forces and motion'], 110, 'intermediate', 'lesson', false, 6),
((SELECT id FROM public.subjects WHERE name = 'Science'), 7, 'Waves and Sound', 'Waves and Sound', 'Investigate the properties of waves and how sound travels through different media. Learn about wave characteristics and their applications in technology.', ARRAY['Describe wave characteristics including frequency, amplitude, and wavelength', 'Explain how sound waves are produced and transmitted', 'Understand the relationship between frequency and pitch', 'Apply wave principles to solve practical problems'], ARRAY['Basic understanding of motion and energy'], 90, 'beginner', 'lesson', false, 7),
((SELECT id FROM public.subjects WHERE name = 'Science'), 8, 'Light and Optics', 'Light and Optics', 'Explore the nature of light and its behavior when interacting with different materials. Learn about reflection, refraction, and the electromagnetic spectrum.', ARRAY['Explain the wave and particle nature of light', 'Understand reflection and refraction principles', 'Apply optical principles to lenses and mirrors', 'Describe the electromagnetic spectrum and its applications'], ARRAY['Understanding of waves and basic physics'], 100, 'intermediate', 'lesson', false, 8),
((SELECT id FROM public.subjects WHERE name = 'Science'), 9, 'Electricity and Magnetism', 'Electricity and Magnetism', 'Discover the fascinating world of electrical and magnetic phenomena. Learn about electric circuits, magnetic fields, and their practical applications.', ARRAY['Understand basic electric circuit principles', 'Explain magnetic fields and their properties', 'Apply electromagnetic principles to real-world devices', 'Solve problems involving electric current and resistance'], ARRAY['Basic understanding of forces and energy'], 120, 'intermediate', 'lesson', false, 9),
((SELECT id FROM public.subjects WHERE name = 'Science'), 10, 'Cell Biology', 'Cell Biology', 'Explore the fundamental unit of life - the cell. Learn about cell structure, function, and how cells work together to form living organisms.', ARRAY['Identify and describe cell structures and their functions', 'Compare and contrast plant and animal cells', 'Understand cellular processes like respiration and photosynthesis', 'Explain how cells maintain homeostasis'], ARRAY['Basic understanding of living things and scientific method'], 100, 'beginner', 'lesson', false, 10)
ON CONFLICT (subject_id, unit_number) DO UPDATE SET
  unit_name = EXCLUDED.unit_name,
  title = EXCLUDED.title,
  description = EXCLUDED.description,
  learning_objectives = EXCLUDED.learning_objectives,
  prerequisites = EXCLUDED.prerequisites,
  estimated_duration_minutes = EXCLUDED.estimated_duration_minutes,
  difficulty_level = EXCLUDED.difficulty_level,
  unit_type = EXCLUDED.unit_type,
  order_index = EXCLUDED.order_index,
  updated_at = NOW();

-- Insert sample practice tests for Mathematics
INSERT INTO public.practice_tests (subject_id, title, description, difficulty_level, total_questions, time_limit_minutes, passing_score) VALUES
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 'Mathematics Fundamentals Test', 'Test your understanding of basic mathematical concepts including numbers, operations, and problem-solving skills.', 'beginner', 8, 30, 70),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 'Algebra and Geometry Test', 'Comprehensive test covering algebraic expressions, linear equations, and basic geometric concepts.', 'intermediate', 10, 45, 75),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 'Advanced Mathematics Test', 'Challenging test covering quadratic equations, functions, and advanced geometric concepts.', 'advanced', 10, 60, 80)
ON CONFLICT (subject_id, title) DO UPDATE SET
  description = EXCLUDED.description,
  difficulty_level = EXCLUDED.difficulty_level,
  total_questions = EXCLUDED.total_questions,
  time_limit_minutes = EXCLUDED.time_limit_minutes,
  passing_score = EXCLUDED.passing_score,
  updated_at = NOW();

-- Insert sample test questions for Mathematics Fundamentals Test
INSERT INTO public.test_questions (test_id, question_text, question_type, options, correct_answer, explanation, points, order_index) VALUES
((SELECT id FROM public.practice_tests WHERE title = 'Mathematics Fundamentals Test'), 'What is the result of 15 + 27?', 'multiple_choice', '{"A": "32", "B": "42", "C": "52", "D": "62"}', 'B', 'Add 15 + 27 = 42', 1, 1),
((SELECT id FROM public.practice_tests WHERE title = 'Mathematics Fundamentals Test'), 'Which of the following is a prime number?', 'multiple_choice', '{"A": "4", "B": "6", "C": "7", "D": "8"}', 'C', '7 is only divisible by 1 and itself, making it prime', 1, 2),
((SELECT id FROM public.practice_tests WHERE title = 'Mathematics Fundamentals Test'), 'What is 3/4 as a decimal?', 'multiple_choice', '{"A": "0.25", "B": "0.5", "C": "0.75", "D": "1.25"}', 'C', '3 divided by 4 equals 0.75', 1, 3),
((SELECT id FROM public.practice_tests WHERE title = 'Mathematics Fundamentals Test'), 'What is the area of a rectangle with length 8 cm and width 5 cm?', 'multiple_choice', '{"A": "13 cm²", "B": "26 cm²", "C": "40 cm²", "D": "45 cm²"}', 'C', 'Area = length × width = 8 × 5 = 40 cm²', 1, 4),
((SELECT id FROM public.practice_tests WHERE title = 'Mathematics Fundamentals Test'), 'What is the next number in the sequence: 2, 4, 8, 16, ?', 'multiple_choice', '{"A": "20", "B": "24", "C": "32", "D": "64"}', 'C', 'Each number is multiplied by 2: 16 × 2 = 32', 1, 5),
((SELECT id FROM public.practice_tests WHERE title = 'Mathematics Fundamentals Test'), 'What is 12% of 150?', 'multiple_choice', '{"A": "12", "B": "15", "C": "18", "D": "20"}', 'C', '12% of 150 = 0.12 × 150 = 18', 1, 6),
((SELECT id FROM public.practice_tests WHERE title = 'Mathematics Fundamentals Test'), 'What is the perimeter of a square with side length 6 cm?', 'multiple_choice', '{"A": "12 cm", "B": "18 cm", "C": "24 cm", "D": "36 cm"}', 'C', 'Perimeter = 4 × side = 4 × 6 = 24 cm', 1, 7),
((SELECT id FROM public.practice_tests WHERE title = 'Mathematics Fundamentals Test'), 'What is the value of x in the equation 2x + 5 = 13?', 'multiple_choice', '{"A": "3", "B": "4", "C": "5", "D": "6"}', 'B', '2x + 5 = 13, so 2x = 8, therefore x = 4', 1, 8);

-- Insert sample test questions for Algebra and Geometry Test
INSERT INTO public.test_questions (test_id, question_text, question_type, options, correct_answer, explanation, points, order_index) VALUES
((SELECT id FROM public.practice_tests WHERE title = 'Algebra and Geometry Test'), 'Simplify: 3x + 2y - x + 4y', 'multiple_choice', '{"A": "2x + 6y", "B": "4x + 6y", "C": "2x + 2y", "D": "4x + 2y"}', 'A', 'Combine like terms: 3x - x = 2x, 2y + 4y = 6y', 1, 1),
((SELECT id FROM public.practice_tests WHERE title = 'Algebra and Geometry Test'), 'Solve for x: 2x - 7 = 15', 'multiple_choice', '{"A": "x = 4", "B": "x = 8", "C": "x = 11", "D": "x = 22"}', 'C', '2x - 7 = 15, so 2x = 22, therefore x = 11', 1, 2),
((SELECT id FROM public.practice_tests WHERE title = 'Algebra and Geometry Test'), 'What is the slope of the line passing through points (2, 3) and (4, 7)?', 'multiple_choice', '{"A": "1", "B": "2", "C": "3", "D": "4"}', 'B', 'Slope = (7-3)/(4-2) = 4/2 = 2', 1, 3),
((SELECT id FROM public.practice_tests WHERE title = 'Algebra and Geometry Test'), 'What is the area of a triangle with base 10 cm and height 8 cm?', 'multiple_choice', '{"A": "18 cm²", "B": "40 cm²", "C": "80 cm²", "D": "160 cm²"}', 'B', 'Area = (1/2) × base × height = (1/2) × 10 × 8 = 40 cm²', 1, 4),
((SELECT id FROM public.practice_tests WHERE title = 'Algebra and Geometry Test'), 'What is the circumference of a circle with radius 5 cm?', 'multiple_choice', '{"A": "10π cm", "B": "25π cm", "C": "10 cm", "D": "25 cm"}', 'A', 'Circumference = 2πr = 2π × 5 = 10π cm', 1, 5),
((SELECT id FROM public.practice_tests WHERE title = 'Algebra and Geometry Test'), 'Factor: x² - 9', 'multiple_choice', '{"A": "(x-3)(x+3)", "B": "(x-9)(x+1)", "C": "(x-3)²", "D": "Cannot be factored"}', 'A', 'This is a difference of squares: x² - 9 = (x-3)(x+3)', 1, 6),
((SELECT id FROM public.practice_tests WHERE title = 'Algebra and Geometry Test'), 'What is the volume of a cube with side length 4 cm?', 'multiple_choice', '{"A": "16 cm³", "B": "32 cm³", "C": "64 cm³", "D": "128 cm³"}', 'C', 'Volume = side³ = 4³ = 64 cm³', 1, 7),
((SELECT id FROM public.practice_tests WHERE title = 'Algebra and Geometry Test'), 'What is the y-intercept of the line y = 3x - 6?', 'multiple_choice', '{"A": "-6", "B": "-2", "C": "2", "D": "6"}', 'A', 'In y = mx + b form, b is the y-intercept, which is -6', 1, 8),
((SELECT id FROM public.practice_tests WHERE title = 'Algebra and Geometry Test'), 'What is the area of a circle with radius 6 cm?', 'multiple_choice', '{"A": "12π cm²", "B": "36π cm²", "C": "72π cm²", "D": "144π cm²"}', 'B', 'Area = πr² = π × 6² = 36π cm²', 1, 9),
((SELECT id FROM public.practice_tests WHERE title = 'Algebra and Geometry Test'), 'Solve the system: x + y = 10, x - y = 2', 'multiple_choice', '{"A": "x=6, y=4", "B": "x=4, y=6", "C": "x=8, y=2", "D": "x=2, y=8"}', 'A', 'Adding the equations: 2x = 12, so x = 6. Substituting: 6 + y = 10, so y = 4', 1, 10);

-- Insert sample test questions for Advanced Mathematics Test
INSERT INTO public.test_questions (test_id, question_text, question_type, options, correct_answer, explanation, points, order_index) VALUES
((SELECT id FROM public.practice_tests WHERE title = 'Advanced Mathematics Test'), 'What are the solutions to x² - 5x + 6 = 0?', 'multiple_choice', '{"A": "x = 2, x = 3", "B": "x = -2, x = -3", "C": "x = 1, x = 6", "D": "x = -1, x = -6"}', 'A', 'Factor: (x-2)(x-3) = 0, so x = 2 or x = 3', 1, 1),
((SELECT id FROM public.practice_tests WHERE title = 'Advanced Mathematics Test'), 'What is the vertex of the parabola y = x² - 4x + 3?', 'multiple_choice', '{"A": "(2, -1)", "B": "(-2, 1)", "C": "(4, 3)", "D": "(-4, 3)"}', 'A', 'Complete the square: y = (x-2)² - 1, so vertex is (2, -1)', 1, 2),
((SELECT id FROM public.practice_tests WHERE title = 'Advanced Mathematics Test'), 'What is the domain of f(x) = √(x - 3)?', 'multiple_choice', '{"A": "x ≥ 0", "B": "x ≥ 3", "C": "x > 3", "D": "All real numbers"}', 'B', 'The expression under the square root must be non-negative, so x - 3 ≥ 0, therefore x ≥ 3', 1, 3),
((SELECT id FROM public.practice_tests WHERE title = 'Advanced Mathematics Test'), 'What is the derivative of f(x) = 3x² + 2x - 1?', 'multiple_choice', '{"A": "6x + 2", "B": "3x + 2", "C": "6x - 1", "D": "3x² + 2"}', 'A', 'Using power rule: f''(x) = 6x + 2', 1, 4),
((SELECT id FROM public.practice_tests WHERE title = 'Advanced Mathematics Test'), 'What is the value of sin(30°)?', 'multiple_choice', '{"A": "1/2", "B": "√2/2", "C": "√3/2", "D": "1"}', 'A', 'sin(30°) = 1/2', 1, 5),
((SELECT id FROM public.practice_tests WHERE title = 'Advanced Mathematics Test'), 'What is the limit as x approaches 2 of (x² - 4)/(x - 2)?', 'multiple_choice', '{"A": "0", "B": "2", "C": "4", "D": "Undefined"}', 'C', 'Factor: (x-2)(x+2)/(x-2) = x+2, so limit is 2+2 = 4', 1, 6),
((SELECT id FROM public.practice_tests WHERE title = 'Advanced Mathematics Test'), 'What is the integral of 2x dx?', 'multiple_choice', '{"A": "x² + C", "B": "2x² + C", "C": "x²/2 + C", "D": "2x + C"}', 'A', '∫2x dx = 2(x²/2) + C = x² + C', 1, 7),
((SELECT id FROM public.practice_tests WHERE title = 'Advanced Mathematics Test'), 'What is the probability of rolling a sum of 7 with two dice?', 'multiple_choice', '{"A": "1/6", "B": "1/12", "C": "1/36", "D": "1/18"}', 'A', 'There are 6 ways to get sum 7: (1,6), (2,5), (3,4), (4,3), (5,2), (6,1) out of 36 total outcomes', 1, 8),
((SELECT id FROM public.practice_tests WHERE title = 'Advanced Mathematics Test'), 'What is the equation of the circle with center (3, -2) and radius 5?', 'multiple_choice', '{"A": "(x-3)² + (y+2)² = 25", "B": "(x+3)² + (y-2)² = 25", "C": "(x-3)² + (y+2)² = 5", "D": "(x+3)² + (y-2)² = 5"}', 'A', 'Circle equation: (x-h)² + (y-k)² = r², so (x-3)² + (y+2)² = 25', 1, 9),
((SELECT id FROM public.practice_tests WHERE title = 'Advanced Mathematics Test'), 'What is the value of log₂(8)?', 'multiple_choice', '{"A": "2", "B": "3", "C": "4", "D": "8"}', 'B', 'log₂(8) = 3 because 2³ = 8', 1, 10);

-- Insert AI Quiz Questions for Mathematics
INSERT INTO public.ai_quiz_questions (subject_id, question_text, question_type, options, correct_answer, explanation, difficulty_level, topic, learning_objective) VALUES
-- Mathematics Questions
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 'What is the value of 7 × 8?', 'multiple_choice', '{"A": "54", "B": "56", "C": "58", "D": "60"}', 'B', '7 × 8 = 56', 'beginner', 'Basic Multiplication', 'Master basic multiplication facts'),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 'Solve for x: 2x + 5 = 13', 'multiple_choice', '{"A": "x = 3", "B": "x = 4", "C": "x = 5", "D": "x = 6"}', 'B', '2x + 5 = 13, so 2x = 8, therefore x = 4', 'intermediate', 'Algebra', 'Solve linear equations'),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 'What is the area of a circle with radius 5 cm?', 'multiple_choice', '{"A": "25π cm²", "B": "10π cm²", "C": "50π cm²", "D": "100π cm²"}', 'A', 'Area = πr² = π × 5² = 25π cm²', 'intermediate', 'Geometry', 'Calculate circle area'),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 'What is the derivative of x³?', 'multiple_choice', '{"A": "3x²", "B": "x²", "C": "3x", "D": "x³/3"}', 'A', 'Using power rule: d/dx(x³) = 3x²', 'advanced', 'Calculus', 'Apply differentiation rules'),
((SELECT id FROM public.subjects WHERE name = 'Mathematics'), 'What is the probability of rolling a 6 on a fair die?', 'multiple_choice', '{"A": "1/6", "B": "1/3", "C": "1/2", "D": "1/4"}', 'A', 'There is 1 favorable outcome out of 6 possible outcomes', 'beginner', 'Probability', 'Understand basic probability'),

-- Science Questions
((SELECT id FROM public.subjects WHERE name = 'Science'), 'What is the chemical symbol for water?', 'multiple_choice', '{"A": "H2O", "B": "CO2", "C": "NaCl", "D": "O2"}', 'A', 'Water is composed of 2 hydrogen atoms and 1 oxygen atom', 'beginner', 'Chemistry', 'Identify chemical formulas'),
((SELECT id FROM public.subjects WHERE name = 'Science'), 'What is the speed of light in vacuum?', 'multiple_choice', '{"A": "3 × 10⁸ m/s", "B": "3 × 10⁶ m/s", "C": "3 × 10¹⁰ m/s", "D": "3 × 10¹² m/s"}', 'A', 'The speed of light in vacuum is approximately 3 × 10⁸ meters per second', 'intermediate', 'Physics', 'Know fundamental constants'),
((SELECT id FROM public.subjects WHERE name = 'Science'), 'What is the powerhouse of the cell?', 'multiple_choice', '{"A": "Nucleus", "B": "Mitochondria", "C": "Ribosome", "D": "Cell membrane"}', 'B', 'Mitochondria produce ATP, the energy currency of the cell', 'beginner', 'Biology', 'Understand cell organelles'),
((SELECT id FROM public.subjects WHERE name = 'Science'), 'What is the pH of pure water?', 'multiple_choice', '{"A": "5", "B": "6", "C": "7", "D": "8"}', 'C', 'Pure water has a neutral pH of 7', 'intermediate', 'Chemistry', 'Understand pH scale'),
((SELECT id FROM public.subjects WHERE name = 'Science'), 'What type of rock is formed from cooled magma?', 'multiple_choice', '{"A": "Sedimentary", "B": "Metamorphic", "C": "Igneous", "D": "Fossil"}', 'C', 'Igneous rocks form from cooled and solidified magma or lava', 'beginner', 'Earth Science', 'Classify rock types'),

-- Literature Questions
((SELECT id FROM public.subjects WHERE name = 'Literature'), 'Who wrote "Romeo and Juliet"?', 'multiple_choice', '{"A": "Charles Dickens", "B": "William Shakespeare", "C": "Jane Austen", "D": "Mark Twain"}', 'B', 'William Shakespeare wrote the famous tragedy "Romeo and Juliet"', 'beginner', 'Classical Literature', 'Identify major authors'),
((SELECT id FROM public.subjects WHERE name = 'Literature'), 'What literary device is used in "The stars danced playfully in the moonlit sky"?', 'multiple_choice', '{"A": "Metaphor", "B": "Simile", "C": "Personification", "D": "Alliteration"}', 'C', 'Personification gives human qualities to non-human things (stars dancing)', 'intermediate', 'Literary Devices', 'Identify literary techniques'),
((SELECT id FROM public.subjects WHERE name = 'Literature'), 'In which genre would you classify "1984" by George Orwell?', 'multiple_choice', '{"A": "Romance", "B": "Mystery", "C": "Dystopian Fiction", "D": "Historical Fiction"}', 'C', '1984 is a classic dystopian novel about totalitarian control', 'intermediate', 'Genre Classification', 'Understand literary genres'),
((SELECT id FROM public.subjects WHERE name = 'Literature'), 'What is the main theme of "To Kill a Mockingbird"?', 'multiple_choice', '{"A": "Love conquers all", "B": "Racial injustice and moral growth", "C": "The power of friendship", "D": "Time heals all wounds"}', 'B', 'The novel explores racial injustice and Scout''s moral development', 'advanced', 'Theme Analysis', 'Analyze literary themes'),
((SELECT id FROM public.subjects WHERE name = 'Literature'), 'Who is the protagonist in "The Great Gatsby"?', 'multiple_choice', '{"A": "Tom Buchanan", "B": "Daisy Buchanan", "C": "Nick Carraway", "D": "Jay Gatsby"}', 'C', 'Nick Carraway is the narrator and protagonist who observes Gatsby', 'intermediate', 'Character Analysis', 'Identify main characters'),

-- History Questions
((SELECT id FROM public.subjects WHERE name = 'History'), 'In which year did World War II end?', 'multiple_choice', '{"A": "1944", "B": "1945", "C": "1946", "D": "1947"}', 'B', 'World War II ended in 1945 with the surrender of Japan', 'beginner', 'World Wars', 'Know major historical dates'),
((SELECT id FROM public.subjects WHERE name = 'History'), 'Who was the first President of the United States?', 'multiple_choice', '{"A": "Thomas Jefferson", "B": "John Adams", "C": "George Washington", "D": "Benjamin Franklin"}', 'C', 'George Washington was the first President, serving from 1789-1797', 'beginner', 'American History', 'Know founding figures'),
((SELECT id FROM public.subjects WHERE name = 'History'), 'What was the name of the ship that brought the Pilgrims to America?', 'multiple_choice', '{"A": "Santa Maria", "B": "Mayflower", "C": "Titanic", "D": "Endeavour"}', 'B', 'The Mayflower brought the Pilgrims to Plymouth in 1620', 'intermediate', 'Colonial America', 'Understand early American history'),
((SELECT id FROM public.subjects WHERE name = 'History'), 'Which ancient wonder was located in Alexandria?', 'multiple_choice', '{"A": "Hanging Gardens", "B": "Lighthouse of Alexandria", "C": "Colossus of Rhodes", "D": "Temple of Artemis"}', 'B', 'The Lighthouse of Alexandria was one of the Seven Wonders', 'intermediate', 'Ancient Civilizations', 'Know ancient wonders'),
((SELECT id FROM public.subjects WHERE name = 'History'), 'What was the main cause of the American Civil War?', 'multiple_choice', '{"A": "Economic differences", "B": "Slavery", "C": "States rights", "D": "All of the above"}', 'D', 'The Civil War was caused by a complex mix of slavery, states rights, and economic factors', 'advanced', 'Civil War', 'Understand complex historical causes'),

-- Computer Science Questions
((SELECT id FROM public.subjects WHERE name = 'Computer Science'), 'What does CPU stand for?', 'multiple_choice', '{"A": "Central Processing Unit", "B": "Computer Processing Unit", "C": "Central Program Unit", "D": "Computer Program Unit"}', 'A', 'CPU stands for Central Processing Unit, the brain of the computer', 'beginner', 'Hardware', 'Understand computer components'),
((SELECT id FROM public.subjects WHERE name = 'Computer Science'), 'Which programming language is known for web development?', 'multiple_choice', '{"A": "Python", "B": "JavaScript", "C": "C++", "D": "Assembly"}', 'B', 'JavaScript is primarily used for web development and frontend programming', 'beginner', 'Programming Languages', 'Know programming language uses'),
((SELECT id FROM public.subjects WHERE name = 'Computer Science'), 'What is the time complexity of binary search?', 'multiple_choice', '{"A": "O(n)", "B": "O(log n)", "C": "O(n²)", "D": "O(1)"}', 'B', 'Binary search has O(log n) time complexity as it halves the search space each time', 'intermediate', 'Algorithms', 'Understand algorithm complexity'),
((SELECT id FROM public.subjects WHERE name = 'Computer Science'), 'What does HTML stand for?', 'multiple_choice', '{"A": "HyperText Markup Language", "B": "High Tech Modern Language", "C": "Home Tool Markup Language", "D": "Hyperlink and Text Markup Language"}', 'A', 'HTML stands for HyperText Markup Language, used for web pages', 'beginner', 'Web Development', 'Know web technologies'),
((SELECT id FROM public.subjects WHERE name = 'Computer Science'), 'What is a variable in programming?', 'multiple_choice', '{"A": "A fixed value", "B": "A storage location with a name", "C": "A function", "D": "A data type"}', 'B', 'A variable is a storage location that holds data and can be referenced by name', 'beginner', 'Programming Concepts', 'Understand basic programming concepts'),

-- Geography Questions
((SELECT id FROM public.subjects WHERE name = 'Geography'), 'What is the largest continent by area?', 'multiple_choice', '{"A": "Africa", "B": "Asia", "C": "North America", "D": "Europe"}', 'B', 'Asia is the largest continent, covering about 30% of Earth''s land area', 'beginner', 'Continents', 'Know world geography'),
((SELECT id FROM public.subjects WHERE name = 'Geography'), 'Which river is the longest in the world?', 'multiple_choice', '{"A": "Amazon", "B": "Nile", "C": "Mississippi", "D": "Yangtze"}', 'B', 'The Nile River is approximately 4,135 miles long', 'intermediate', 'Physical Geography', 'Know major rivers'),
((SELECT id FROM public.subjects WHERE name = 'Geography'), 'What is the capital of Australia?', 'multiple_choice', '{"A": "Sydney", "B": "Melbourne", "C": "Canberra", "D": "Perth"}', 'C', 'Canberra is the capital city of Australia', 'beginner', 'Capitals', 'Know world capitals'),
((SELECT id FROM public.subjects WHERE name = 'Geography'), 'Which mountain range is the longest in the world?', 'multiple_choice', '{"A": "Himalayas", "B": "Andes", "C": "Rocky Mountains", "D": "Alps"}', 'B', 'The Andes Mountains stretch about 4,300 miles along South America', 'intermediate', 'Physical Geography', 'Know mountain ranges'),
((SELECT id FROM public.subjects WHERE name = 'Geography'), 'What percentage of Earth''s surface is covered by water?', 'multiple_choice', '{"A": "60%", "B": "71%", "C": "80%", "D": "90%"}', 'B', 'Approximately 71% of Earth''s surface is covered by water', 'beginner', 'Physical Geography', 'Understand Earth''s composition'),

-- Art & Design Questions
((SELECT id FROM public.subjects WHERE name = 'Art & Design'), 'Who painted the "Mona Lisa"?', 'multiple_choice', '{"A": "Vincent van Gogh", "B": "Pablo Picasso", "C": "Leonardo da Vinci", "D": "Michelangelo"}', 'C', 'Leonardo da Vinci painted the famous "Mona Lisa" in the 16th century', 'beginner', 'Art History', 'Know famous artists and works'),
((SELECT id FROM public.subjects WHERE name = 'Art & Design'), 'What is the primary color that, when mixed with blue, creates purple?', 'multiple_choice', '{"A": "Yellow", "B": "Red", "C": "Green", "D": "Orange"}', 'B', 'Red and blue are primary colors that mix to create purple', 'beginner', 'Color Theory', 'Understand color mixing'),
((SELECT id FROM public.subjects WHERE name = 'Art & Design'), 'Which art movement is characterized by bold colors and geometric shapes?', 'multiple_choice', '{"A": "Impressionism", "B": "Cubism", "C": "Realism", "D": "Baroque"}', 'B', 'Cubism, pioneered by Picasso and Braque, uses geometric shapes and multiple perspectives', 'intermediate', 'Art Movements', 'Identify art movements'),
((SELECT id FROM public.subjects WHERE name = 'Art & Design'), 'What is the technique of creating images by cutting and pasting paper called?', 'multiple_choice', '{"A": "Collage", "B": "Decoupage", "C": "Origami", "D": "Papier-mâché"}', 'A', 'Collage is the art technique of creating compositions by pasting various materials', 'beginner', 'Art Techniques', 'Know art techniques'),
((SELECT id FROM public.subjects WHERE name = 'Art & Design'), 'Who sculpted "David"?', 'multiple_choice', '{"A": "Leonardo da Vinci", "B": "Michelangelo", "C": "Donatello", "D": "Raphael"}', 'B', 'Michelangelo sculpted the famous "David" statue in Florence', 'intermediate', 'Sculpture', 'Know famous sculptors'),

-- Music Questions
((SELECT id FROM public.subjects WHERE name = 'Music'), 'How many beats are in a measure of 4/4 time?', 'multiple_choice', '{"A": "2", "B": "3", "C": "4", "D": "6"}', 'C', '4/4 time means 4 beats per measure, with quarter notes getting 1 beat each', 'beginner', 'Music Theory', 'Understand time signatures'),
((SELECT id FROM public.subjects WHERE name = 'Music'), 'What is the highest female voice type?', 'multiple_choice', '{"A": "Alto", "B": "Mezzo-soprano", "C": "Soprano", "D": "Contralto"}', 'C', 'Soprano is the highest female voice type', 'beginner', 'Vocal Music', 'Know voice classifications'),
((SELECT id FROM public.subjects WHERE name = 'Music'), 'Which instrument family does the violin belong to?', 'multiple_choice', '{"A": "Woodwinds", "B": "Brass", "C": "Strings", "D": "Percussion"}', 'C', 'The violin is a string instrument played with a bow', 'beginner', 'Instruments', 'Classify musical instruments'),
((SELECT id FROM public.subjects WHERE name = 'Music'), 'What does "forte" mean in music?', 'multiple_choice', '{"A": "Soft", "B": "Loud", "C": "Fast", "D": "Slow"}', 'B', 'Forte (f) means to play loudly', 'intermediate', 'Musical Terms', 'Understand musical dynamics'),
((SELECT id FROM public.subjects WHERE name = 'Music'), 'Who composed "The Four Seasons"?', 'multiple_choice', '{"A": "Bach", "B": "Mozart", "C": "Vivaldi", "D": "Beethoven"}', 'C', 'Antonio Vivaldi composed "The Four Seasons" in the Baroque period', 'intermediate', 'Classical Music', 'Know classical composers'),

-- Physics Questions
((SELECT id FROM public.subjects WHERE name = 'Physics'), 'What is the unit of force in the metric system?', 'multiple_choice', '{"A": "Joule", "B": "Newton", "C": "Watt", "D": "Pascal"}', 'B', 'Force is measured in Newtons (N) in the metric system', 'beginner', 'Units and Measurement', 'Know SI units'),
((SELECT id FROM public.subjects WHERE name = 'Physics'), 'What is the acceleration due to gravity on Earth?', 'multiple_choice', '{"A": "9.8 m/s²", "B": "10 m/s²", "C": "8.9 m/s²", "D": "11.2 m/s²"}', 'A', 'The acceleration due to gravity on Earth is approximately 9.8 m/s²', 'beginner', 'Mechanics', 'Understand gravitational acceleration'),
((SELECT id FROM public.subjects WHERE name = 'Physics'), 'What happens to the frequency of a wave when its wavelength increases?', 'multiple_choice', '{"A": "Increases", "B": "Decreases", "C": "Stays the same", "D": "Becomes zero"}', 'B', 'Frequency and wavelength are inversely related: f = v/λ', 'intermediate', 'Waves', 'Understand wave properties'),
((SELECT id FROM public.subjects WHERE name = 'Physics'), 'What is the first law of thermodynamics?', 'multiple_choice', '{"A": "Energy cannot be created or destroyed", "B": "Entropy always increases", "C": "Absolute zero cannot be reached", "D": "Heat flows from hot to cold"}', 'A', 'The first law states that energy is conserved in a closed system', 'advanced', 'Thermodynamics', 'Understand thermodynamic laws'),
((SELECT id FROM public.subjects WHERE name = 'Physics'), 'What type of lens causes light rays to converge?', 'multiple_choice', '{"A": "Concave lens", "B": "Convex lens", "C": "Plane lens", "D": "Bifocal lens"}', 'B', 'A convex (converging) lens causes parallel light rays to converge to a focal point', 'intermediate', 'Optics', 'Understand lens behavior'),

-- Chemistry Questions
((SELECT id FROM public.subjects WHERE name = 'Chemistry'), 'What is the atomic number of carbon?', 'multiple_choice', '{"A": "6", "B": "12", "C": "14", "D": "16"}', 'A', 'Carbon has 6 protons, so its atomic number is 6', 'beginner', 'Atomic Structure', 'Know atomic numbers'),
((SELECT id FROM public.subjects WHERE name = 'Chemistry'), 'What type of bond forms between a metal and a nonmetal?', 'multiple_choice', '{"A": "Covalent", "B": "Ionic", "C": "Metallic", "D": "Hydrogen"}', 'B', 'Ionic bonds form between metals and nonmetals through electron transfer', 'intermediate', 'Chemical Bonding', 'Understand bond types'),
((SELECT id FROM public.subjects WHERE name = 'Chemistry'), 'What is the pH of a solution with [H⁺] = 1 × 10⁻³ M?', 'multiple_choice', '{"A": "1", "B": "2", "C": "3", "D": "4"}', 'C', 'pH = -log[H⁺] = -log(1 × 10⁻³) = 3', 'intermediate', 'Acids and Bases', 'Calculate pH'),
((SELECT id FROM public.subjects WHERE name = 'Chemistry'), 'What is the molecular formula for glucose?', 'multiple_choice', '{"A": "C₆H₁₂O₆", "B": "C₆H₁₀O₅", "C": "C₅H₁₂O₆", "D": "C₆H₁₄O₆"}', 'A', 'Glucose has the molecular formula C₆H₁₂O₆', 'intermediate', 'Organic Chemistry', 'Know molecular formulas'),
((SELECT id FROM public.subjects WHERE name = 'Chemistry'), 'What is the process called when a solid changes directly to a gas?', 'multiple_choice', '{"A": "Melting", "B": "Sublimation", "C": "Evaporation", "D": "Condensation"}', 'B', 'Sublimation is the direct transition from solid to gas phase', 'beginner', 'States of Matter', 'Understand phase changes'),

-- Biology Questions
((SELECT id FROM public.subjects WHERE name = 'Biology'), 'What is the basic unit of life?', 'multiple_choice', '{"A": "Tissue", "B": "Organ", "C": "Cell", "D": "Organism"}', 'C', 'The cell is the basic structural and functional unit of all living organisms', 'beginner', 'Cell Biology', 'Understand fundamental biology'),
((SELECT id FROM public.subjects WHERE name = 'Biology'), 'What process do plants use to make their own food?', 'multiple_choice', '{"A": "Respiration", "B": "Photosynthesis", "C": "Digestion", "D": "Fermentation"}', 'B', 'Photosynthesis converts light energy into chemical energy (glucose)', 'beginner', 'Plant Biology', 'Understand plant processes'),
((SELECT id FROM public.subjects WHERE name = 'Biology'), 'What is the powerhouse of the cell?', 'multiple_choice', '{"A": "Nucleus", "B": "Mitochondria", "C": "Ribosome", "D": "Endoplasmic reticulum"}', 'B', 'Mitochondria produce ATP, the energy currency of the cell', 'beginner', 'Cell Biology', 'Know cell organelles'),
((SELECT id FROM public.subjects WHERE name = 'Biology'), 'What type of blood cells carry oxygen?', 'multiple_choice', '{"A": "White blood cells", "B": "Platelets", "C": "Red blood cells", "D": "Plasma cells"}', 'C', 'Red blood cells contain hemoglobin which carries oxygen', 'intermediate', 'Human Biology', 'Understand blood components'),
((SELECT id FROM public.subjects WHERE name = 'Biology'), 'What is the process by which species change over time?', 'multiple_choice', '{"A": "Adaptation", "B": "Evolution", "C": "Mutation", "D": "Selection"}', 'B', 'Evolution is the process by which species change over generations', 'intermediate', 'Evolution', 'Understand evolutionary concepts');

-- Verify the setup
SELECT 'Database setup completed successfully!' as status;
SELECT COUNT(*) as subjects_count FROM public.subjects;
SELECT COUNT(*) as units_count FROM public.subject_units;
SELECT COUNT(*) as ai_quiz_questions_count FROM public.ai_quiz_questions;
SELECT column_name, data_type FROM information_schema.columns WHERE table_name = 'subject_units' AND column_name = 'order_index';

