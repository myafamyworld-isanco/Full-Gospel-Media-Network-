# FULL GOSPEL MEDIA NETWORK — final Supabase activation

The website code and public Supabase connection are now in GitHub. The database still needs to be installed inside the owner's Supabase dashboard; that action cannot be performed from this GitHub connection.

## A. Install the database (one-time)
1. Open the Supabase project for FULL GOSPEL MEDIA NETWORK.
2. Open **SQL Editor** → **New query**.
3. Open this repository file: [supabase/schema.sql](https://github.com/myafamyworld-isanco/Full-Gospel-Media-Network-/blob/main/supabase/schema.sql).
4. Copy the entire file, paste it into SQL Editor, and press **Run**.
5. Confirm it says the query ran successfully.

This creates presenter profiles, the registration trigger, and row-level security policies. New presenters start as pending. Only an approved administrator can approve or reject them.

## B. Create the first administrator
1. Open the live website: https://myafamyworld-isanco.github.io/Full-Gospel-Media-Network-/
2. Open **Presenter Portal** and register an account using an email address you control. Check your email and confirm the account if Supabase asks.
3. In Supabase, open **SQL Editor** → **New query**.
4. Paste the SQL below, replacing the example email with the exact email used for your website registration, then press **Run**:

```sql
update public.profiles
set role = 'admin', approval_status = 'approved', updated_at = now()
where id = (
  select id from auth.users
  where lower(email) = lower('YOUR-ADMIN-EMAIL@example.com')
);
```

5. Check that exactly one row was updated. Sign out of the website and sign in again. Your account should show the Administrator dashboard.

## C. Test presenter approval
Register a second account using a different email address. Sign in as the administrator, open the Presenter Portal and approve or reject the pending application.

## Security
- Browser configuration contains only the Project URL and public publishable key.
- Never place a Supabase secret/service-role key or database password in website code.
- A secret key was accidentally pasted into the chat earlier. Rotate/revoke that exposed key in Supabase API Keys. Do not share its replacement.
- Keep email confirmation enabled if possible.

## What is ready and what is not
**Prepared in the website/repository:** live YouTube player, presenter registration and sign-in interface, profile/approval dashboard code, public Supabase configuration, database schema and setup instructions.

**Needs the owner's one-time Supabase action:** run the SQL schema and promote the first registered account to administrator.

**Not yet implemented:** actual live broadcast starting/ending from the website, Facebook/YouTube simulcasting, Facebook Page integration, radio streaming, and a full content-upload admin system. The platform selection currently records a presenter's preference; it does not itself transmit a live broadcast.


## Two administrator accounts
The network will have two separate administrator accounts: the main administrator and one trusted second administrator. Both accounts use their own email and password; never share login credentials.

After the first administrator has been created and approved using section B above:
1. Ask the second administrator to register separately through the website's Presenter Portal using their own email address.
2. Confirm that they have verified their email and that their profile exists in Supabase Authentication → Users.
3. In SQL Editor, run the following, replacing the email with the second administrator's exact registered email:

```sql
update public.profiles
set role = 'admin', approval_status = 'approved', updated_at = now()
where id = (
  select id from auth.users
  where lower(email) = lower('SECOND-ADMIN-EMAIL@example.com')
);
```

4. Confirm exactly one row was updated. The second administrator can then sign in independently and access the administrator dashboard.

Both administrators currently have the same permissions in the prepared portal. Keep administrator access limited to two trusted people. If either person's access must be withdrawn, change their profile role to presenter or revoke their account through the Supabase dashboard.
