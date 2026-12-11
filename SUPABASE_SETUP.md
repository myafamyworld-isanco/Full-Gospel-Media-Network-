# FULL GOSPEL MEDIA NETWORK — Supabase setup

This repository is a GitHub Pages static website. Supabase will provide authentication and protected presenter profiles. The website does not yet start or relay live broadcasts; that requires a separate streaming integration after accounts are working.

## 1. Create your Supabase project
1. Open https://supabase.com/ and create an account using an email address you control.
2. Create a new project named `full-gospel-media-network`.
3. Choose a strong database password and keep it private.
4. Select a nearby region if available (South Africa region if offered).
5. Wait for the project to finish provisioning.

## 2. Create the presenter database
1. In your Supabase project, open **SQL Editor**.
2. Choose **New query**.
3. Open the repository file `supabase/schema.sql`, copy all its contents, paste them into SQL Editor and press **Run**.
4. Confirm the query completes successfully.

The schema creates a profile for each registered account. New accounts are presenters with status **pending**. Row Level Security is enabled; presenters can read their own profile, while only an already-approved administrator can approve accounts or change roles.

## 3. Create the first administrator safely
1. In Supabase, open **Authentication → Users**.
2. Add the administrator user yourself using an email address you control, and complete any email confirmation required.
3. Open **SQL Editor** and run the following, replacing the email with the exact administrator email you just created:

```sql
update public.profiles
set role = 'admin', approval_status = 'approved'
where id = (
  select id from auth.users
  where lower(email) = lower('YOUR-ADMIN-EMAIL@example.com')
);
```

4. Check that exactly one profile was updated. Do not share your password or database password.

## 4. Public website connection details
When the project is ready, open **Project Settings → API** (or **Connect**) and copy:
- Project URL
- Publishable key (or legacy anon/public key)

These two values are intended for a browser application when Row Level Security is correctly enabled. Do **not** copy, publish, or send the service_role/secret key. Never put a database password in website code.

## 5. What to send back here
Send only the **Project URL** and **publishable/anon key**. They are browser-public credentials, not your password. I can then connect the website sign-in and presenter registration screens to your project.

## Current capabilities and limitations
- Database schema for presenter profiles and approval status: prepared.
- Safe first-admin bootstrap instructions: prepared.
- Website authentication UI and connection: not yet activated; waiting for your project URL and publishable key.
- Actual YouTube/Facebook live broadcasting: not connected. Presenter account approval alone does not grant live-streaming capability. We will add platform authorisation and a streaming workflow as a separate step.
