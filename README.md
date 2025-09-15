# AdaptiveLearn AI - Student Performance Tracking Platform

A comprehensive learning platform with Supabase integration for tracking student performance, managing learning goals, and providing personalized educational experiences.

## Features

- **User Authentication**: Complete login/registration system with Supabase Auth
- **Student Performance Tracking**: Real-time tracking of quiz scores, study sessions, and progress
- **Personalized Learning Goals**: Create, manage, and track learning objectives
- **Adaptive Quizzes**: Subject-based quizzes with performance tracking
- **Profile Management**: User profiles with learning statistics
- **Database Integration**: Full Supabase integration with Row Level Security (RLS)

## Tech Stack

- **Frontend**: React 18 + TypeScript + Vite
- **Styling**: Tailwind CSS
- **Database**: Supabase (PostgreSQL)
- **Authentication**: Supabase Auth
- **Icons**: Lucide React

## Setup Instructions

### 1. Environment Setup

1. Create a new Supabase project at [supabase.com](https://supabase.com)
2. Copy your project URL and anon key from the Supabase dashboard
3. Create a `.env.local` file in the project root:

```env
VITE_SUPABASE_URL=your_supabase_url_here
VITE_SUPABASE_ANON_KEY=your_supabase_anon_key_here
```

### 2. Database Setup

1. Open the Supabase SQL Editor
2. Copy and paste the contents of `database-schema.sql` into the editor
3. Run the SQL script to create all tables, indexes, and RLS policies

### 3. Install Dependencies

```bash
npm install
```

### 4. Start Development Server

```bash
npm run dev
```

## Database Schema

The application uses the following main tables:

- **users**: User profiles and authentication data
- **student_profiles**: Student-specific learning data (level, study time, streaks)
- **subjects**: Available learning subjects
- **student_subjects**: Student progress in each subject
- **quiz_sessions**: Quiz attempts and scores
- **study_sessions**: Study time tracking
- **achievements**: Available achievements
- **student_achievements**: Student's earned achievements
- **learning_goals**: Personal learning objectives

## Key Features

### Authentication
- Secure user registration and login
- Profile management with avatar support
- Automatic student profile creation

### Performance Tracking
- Quiz session recording with scores and timing
- Study session tracking with duration and activity type
- Subject progress tracking
- Achievement system

### Learning Goals
- Create personalized learning objectives
- Set target dates and priorities
- Track completion status
- Visual progress indicators

### Adaptive Learning
- Subject-based quiz selection
- Performance-based difficulty adjustment
- AI-powered recommendations
- Progress analytics

## File Structure

```
src/
├── components/
│   ├── auth/           # Authentication components
│   │   ├── Login.tsx
│   │   └── Register.tsx
│   ├── Dashboard.tsx   # Main dashboard
│   ├── Profile.tsx     # User profile page
│   ├── QuizModule.tsx  # Quiz functionality
│   └── ...            # Other components
├── context/
│   ├── AuthContext.tsx    # Authentication context
│   └── LearningContext.tsx # Learning data context
├── lib/
│   └── supabase.ts     # Supabase configuration
├── types/
│   └── database.ts     # TypeScript types for database
└── App.tsx            # Main application component
```

## Usage

1. **Registration**: New users can create accounts with email and password
2. **Login**: Existing users can sign in to access their learning data
3. **Profile**: View and edit user profile information and learning preferences
4. **Quizzes**: Take subject-based quizzes with automatic performance tracking
5. **Goals**: Create and manage personal learning objectives
6. **Analytics**: View learning progress and performance statistics

## Security

- Row Level Security (RLS) enabled on all tables
- Users can only access their own data
- Secure authentication with Supabase Auth
- Environment variables for sensitive configuration

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is licensed under the MIT License.

