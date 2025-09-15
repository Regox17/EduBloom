# Disable Email Confirmation in Supabase

## Quick Fix for Development

### Option 1: Disable Email Confirmation in Supabase Dashboard

1. Go to your Supabase project dashboard
2. Navigate to **Authentication** → **Settings**
3. Find **Email Confirmation** section
4. **Uncheck** "Enable email confirmations"
5. Click **Save**

### Option 2: Run SQL Script to Confirm Existing Users

Run the `confirm-users-for-development.sql` script in your Supabase SQL Editor:

```sql
-- This will confirm all existing users
UPDATE auth.users 
SET email_confirmed_at = NOW()
WHERE email_confirmed_at IS NULL;
```

### Option 3: Check Current User Status

Run this query to see which users need confirmation:

```sql
SELECT 
  email,
  email_confirmed_at,
  CASE 
    WHEN email_confirmed_at IS NOT NULL THEN 'Confirmed'
    ELSE 'Needs Confirmation'
  END as status
FROM auth.users 
ORDER BY created_at DESC;
```

## Why This Happens

Supabase by default requires email confirmation for security. In development, this can be disabled to make testing easier.

## After Fixing

1. **Register a new user** - should work without email confirmation
2. **Sign in immediately** - should work right after registration
3. **No more "check your email" errors**

## For Production

Remember to re-enable email confirmation when deploying to production for security.
