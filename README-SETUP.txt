NOW ENJOY — AUTH + ADMIN STARTER

Files:
- index.html: verification form; stores email and a SHA-256 name hash.
- auth.html: Supabase email/password sign-up and login.
- admin.html: admin-only submissions list.
- supabase.js: Supabase project URL + public anon key configuration.
- supabase-setup.sql: database tables, profile trigger, and Row Level Security policies.
- style.css: shared design.

IMPORTANT SETUP
1. In supabase.js, replace YOUR_SUPABASE_PROJECT_URL and YOUR_SUPABASE_ANON_KEY with your Supabase project's Project URL and anon/public key.
   Never put the service_role key in website files.
2. Open Supabase SQL Editor and run all of supabase-setup.sql.
3. Create an account using auth.html. If email confirmation is enabled, confirm the email.
4. Promote your chosen account to admin by editing the final SQL example in supabase-setup.sql with that exact email and running it.
5. Deploy all files in the same folder/path on your hosting provider. ES modules and Supabase auth need a website server; opening index.html directly as file:// will not work.

SECURITY NOTES
- Supabase Auth handles password storage; this site does not store raw passwords in its own table.
- Admin visibility in the menu is only a convenience. The admin query is also protected by Supabase Row Level Security.
- The verification name is normalized and hashed with SHA-256 in the browser. The raw name is not sent to the database.
- The uploaded password-vault page uses AES-GCM encryption with a random salt and IV, not a stable one-way hash. Therefore its #PX output is not suitable as a repeatable name identifier. This build uses SHA-256 instead.
- For production, consider moving name hashing to a trusted backend if you need stronger abuse resistance. A plain SHA-256 hash of a common name can be guessed; it is pseudonymization, not encryption.


ADMIN ACCESS AND DATA FLOW
- Every successful Supabase sign-up creates an auth.users account. The database trigger creates a matching profiles row with role='user'.
- Logging in does not create a second account; it authenticates the existing account.
- Only a profile whose role is exactly 'admin' can open the admin panel and read verification_submissions.
- admin.html checks the signed-in user's profile role before revealing the admin panel. Supabase Row Level Security also blocks non-admin reads; hiding the menu link is not the security boundary.
- index.html accepts verification only from a signed-in user and requires the entered email to match that user's Supabase Auth email.
- The entered name is normalized and SHA-256 hashed in the browser. The database stores email, user_id, name_hash, and created_at; it does not store the raw name or password.
- Promote an account to admin only by running the commented UPDATE statement in supabase-setup.sql with that account's exact email. Do not add any admin role selector to the public website.
- Configure supabase.js and run the complete SQL setup before deploying. Until then, submissions will not be saved.
