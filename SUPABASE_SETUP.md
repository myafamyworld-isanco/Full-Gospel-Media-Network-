# FULL GOSPEL MEDIA NETWORK — Supabase activation and two-administrator setup

## Current setup
The GitHub website includes the presenter registration/sign-in interface and browser-safe Supabase configuration. The database must be installed in the owner's Supabase dashboard before accounts can work.

## 1. Install or update the database
1. Open the Supabase project.
2. Choose **SQL Editor** → **New query**.
3. Open [supabase/schema.sql](https://github.com/myafamyworld-isanco/Full-Gospel-Media-Network-/blob/main/supabase/schema.sql).
4. Copy the entire SQL file into SQL Editor and press **Run**.
5. Confirm the query completes successfully. The script is safe to re-run and upgrades the earlier starter schema.

New accounts are presenters with pending approval. Row-level security restricts access to each account and approved administrators.

## 2. Create the primary administrator (Owner)
1. Register the primary administrator through the website's Presenter Portal using an email address they control.
2. Complete email confirmation if enabled.
3. In Supabase SQL Editor, replace the example email below with that exact address and run:

```sql
update public.profiles
set role = 'admin', admin_level = 'owner',
    approval_status = 'approved', updated_at = now()
where id = (
  select id from auth.users
  where lower(email) = lower('PRIMARY-ADMIN-EMAIL@example.com')
);
```

Confirm exactly one row was updated. Sign out and sign in again.

## 3. Create the second administrator (Manager)
1. The second trusted person registers separately through Presenter Portal using their own email and password.
2. They confirm their email if requested.
3. In SQL Editor, replace the example email with the second person's exact registered email and run:

```sql
update public.profiles
set role = 'admin', admin_level = 'manager',
    approval_status = 'approved', updated_at = now()
where id = (
  select id from auth.users
  where lower(email) = lower('SECOND-ADMIN-EMAIL@example.com')
);
```

Confirm exactly one row was updated. They can then sign in with their own credentials.

## 4. Permission plan
- **Primary administrator (Owner):** full network administration, presenter approval/rejection, content and programme administration, and control of the second administrator's access.
- **Second administrator (Manager):** can review and approve/reject presenter accounts and coordinate network operations, but cannot modify administrator accounts, promote users to administrator, or change administrator roles.
- **Presenters:** can view their own profile and use presenter features after approval. They cannot approve themselves or manage other accounts.

The database enforces the administrator hierarchy for profile updates. Both administrators can use the content centre. Only the primary Owner can change administrator roles and manage the second administrator's access.

## Security
- Browser code uses only the Project URL and publishable key.
- Never put a Supabase secret/service-role key or database password in the website or chat.
- A secret key was exposed in chat earlier. Revoke/rotate that key in Supabase API Keys; do not share its replacement.
- Keep email confirmation enabled where practical.

## Not yet implemented
The website now includes the administrator content centre interface. It becomes functional only after this complete SQL file has been run and the Owner/Manager accounts have been provisioned. It supports posts, scripture entries, picture uploads, short video uploads (50 MB limit), YouTube video links, content publishing/unpublishing/deletion, and basic website colour/heading/tagline settings. Long videos should be hosted on YouTube and added as links. It does not provide actual start/stop live broadcasting, Facebook/YouTube simulcasting, a Facebook Page connection, or radio streaming.


## 5. Administrator content centre
After completing the SQL setup and signing in as an approved administrator:
1. Open the [Network Control Centre](https://myafamyworld-isanco.github.io/Full-Gospel-Media-Network-/#presenter-portal).
2. Sign in with the administrator email and password.
3. Scroll to **Network Content Centre** below Presenter Applications.
4. Select Announcement, Daily Scripture, Picture, Video Upload or YouTube Video Link.
5. Add a title and message. For picture/video uploads, choose a file. Uploads are limited to 50 MB each. Publish to show the item on the public website.
6. Use Published Content to unpublish or delete items.
7. Under Website Appearance, change the background, accent and blue colours, main heading and tagline, then save.

The public website displays published updates in the **Network Updates & Daily Scripture** section. The media bucket is public for viewing; upload, update and delete permissions are restricted to approved network administrators.
