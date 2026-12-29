# Pentecostal Church App

Flutter app for church members and the church's other website users (leaders, staff, admins).

## Signing in
- **Members** use their **member number or pledge number** (or username or email) and the same password they use on the
  church website. The first time, they use the starting password, confirm the phone number the church has for them and
  create their own password before anything else opens.
- **Everyone else** with an active website login uses their website **username or email** and password, then enters a
  6-digit code emailed to them. Members who also hold another role (leaders, staff) enter the code too.

Users without a member record see Home, Word, Church and Profile (with change password). Pledges, notes, Amens, sending
testimonies and prayer requests, prayer time, notifications and profile editing need a member record. There is no open
registration: an administrator creates the login on the website.

## What members can do
- **Home:** the Word for Today (verse, reflection and prayer) with the member's reading week ("Amen, I have read it"),
  today's prayer and devotional, the latest service summary, announcements, upcoming programs and their pledge summary.
- **Word:** Word for Today with earlier verses, Prayers, Service Summaries, Grow in Faith, Testimonies, Prayer Requests,
  Service Program (with links to songs) and Songs.
- **Pledges:** their own pledges with payment history, and their project and event contributions. Tithe, thanksgiving,
  offertory and Good Samaritan giving is deliberately not shown to members.
- **Prayer time:** a popup at the member's own prayer times and days (Profile > Notification settings).
- **Church:** announcements, upcoming programs, Health and Education department tips
- **Profile:** their details, change password (also changes the website password), sign out

Members can also edit their profile, change or reset their password, send testimonies and prayer requests and choose their reminders.

## Server
The app talks to the member API in the church website repository (`api/member/`) at
`https://pentacostal.kemmytech.com/api/member/`. Before the app is used:
1. Deploy the website code that contains `api/member/`.
2. Run `database/member_mobile_api.sql` on the database (and `database/member_content.sql` for verses, hymns,
   Service Program and tips).
3. Run `mobile_app_login_codes.sql` (emailed sign-in codes) and, for the Word, prayer and fellowship pages,
   `word_and_finance_access.sql`, `member_word_reads.sql`, `member_amens.sql`, `notes_and_word_reading.sql`,
   `prayer_reminders.sql` and `faith_growth.sql`, `church_prayers.sql` from the same folder, in that order.

Sign-in is locked for 15 minutes after 5 failed attempts for the same number (or 20 from one IP address).
Reset codes expire after 15 minutes and allow 5 tries; an account can request 3 codes an hour (10 per IP address).
Sending codes uses the website's SMTP settings and the active `sms_settings` row. A reset signs the member out of the app
on every device. Members with no phone or email on file still need the church office to reset their password.

Sign-in tokens last 90 days; deactivating a member or their login ends app access immediately.

## Development
```
flutter pub get
flutter run                                   # uses https://pentacostal.kemmytech.com/api/member/
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/member/   # local server from the Android emulator
flutter analyze
flutter test                                  # widget tests (the live API test is skipped)
```

To test against a running API:
```
flutter test test/live_api_test.dart --dart-define=LIVE_API_URL=http://127.0.0.1:8000/api/member/ \
  --dart-define=LIVE_MEMBER_NO=<member no> --dart-define=LIVE_PLEDGE_NO=<pledge no> --dart-define=LIVE_PASSWORD=<password>
```

## Releasing
- Android package / iOS bundle id: `org.pentecostal.app`.
- Release builds are still signed with the debug key; set up a release keystore before uploading to Google Play.
- Configure Firebase using the `org.pentecostal.app` Android registration before enabling push notifications.
