# PressureOnce — App Store Connect listing pack (PREPARED, not submitted)

Copy mirrors the live Google Play listing for the same app (source:
`/home/hatch/workspace/google-play-apps/bp-log/release/listing/listing-text-v1.1.md`),
with store wording adapted for the App Store. Pricing parity verified
2026-12-12 from the shipped core + BUILD-RECORD/FILING-PACKET: FREE
(guided reading sessions, unlimited readings, full history, basic
averages — the log itself is never paywalled) + $0.99 `pro_unlock`
(up to 4 profiles, visit-pack PDF, CSV export, full stats,
backup & restore).

## Identity
- **Name:** `PressureOnce: BP Log` (20 — exact Play title parity)
- **Subtitle:** `Guided BP reading sessions` (26)
- **Bundle ID:** com.mergifystudios.pressureonce
- **SKU:** pressureonce-ios
- **Categories:** Health & Fitness (primary) — Play: Health & Fitness
- **Price:** Free app + one $0.99 non-consumable IAP `pro_unlock` (StoreKit product `pressureonce_pro_unlock`, submitted with the version; paywall screenshot in the review pack). No subscriptions.
- **Age rating:** expected 4+ (questionnaire at submission; no objectionable content).

## Promotional text (170 chars)
Your clinician asked you to keep a home blood-pressure log. PressureOnce walks you through clinic-style guided reading sessions — and the log itself is free, forever.

## Description
Your clinician asked you to keep a home blood-pressure log. The big
tracker apps answer with weekly subscriptions, ads, free tiers that cap
your readings at 10 or 25 — and histories that vanish behind a paywall
or an update.

PressureOnce is a notebook, not a service. You take a reading with your
own cuff, type the numbers, and they stay on your phone: every reading,
forever, free.

NEW IN 1.1 — GUIDED READING SESSIONS (FREE)
Clinics don't take one quick reading. They rest you first, then take
two or three readings a minute apart and average them. PressureOnce
walks you through the same routine at home:

• A pre-reading checklist: rested, seated, back supported, feet flat,
  arm supported at heart level, quiet — no caffeine or exercise in the
  last 30 minutes
• A built-in 5-minute rest timer
• Reading 1, a 1-minute wait, reading 2 — and an optional third
• The session average is logged as the entry; the individual readings
  stay inside the session, one tap away

Sessions are free, forever — they're the point of the app. You can
abandon a session at any point and nothing is logged, and plain
single-entry logging works exactly as it always did.

NEW IN 1.2 — MEASUREMENT REMINDERS (FREE)
A morning and/or evening nudge on the weekdays you choose, set on this
phone only. Times are approximate, and reminders resume when you open
the app after a restart.

A LOG, NOT A MONITOR
PressureOnce does not measure your blood pressure — no app can. Your
cuff takes the reading; PressureOnce keeps the record. It does not
diagnose, classify, or interpret your readings, and it is not a medical
device. Share the log with your clinician and talk to them about what
your readings mean.

EVERYDAY CONVENIENCE
• One tap repeats your last entry — same numbers, new timestamp
• Keep a medication list and tap which ones you'd taken when a reading
  was taken — a record for you and your clinician, nothing more
• Guided session and manual entry are both one tap from the home screen

PRIVATE BY CONSTRUCTION
PressureOnce has no account, no cloud, and no ads — your readings never
leave your phone through the app. Nothing to sign up for, nothing
tracking you.

FREE, FOREVER
• Guided reading sessions — checklist, rest timer, timed repeats,
  session averages
• Measurement reminders — morning/evening, on your weekdays
• Unlimited readings — no cap, ever
• Full history, grouped by day
• Averages: overall, 7-day, 30-day
• Left/right arm, pulse, notes, medication check-off
• Repeat-last-entry prefill

PRO — $0.99, ONE TIME (no subscription, ever)
• Up to 4 profiles on one device — one shared household cuff, separate
  logs, stats and exports for each person
• Visit pack PDF: averages, morning/evening split, medication list and
  session detail, ready to print or share at appointments
• CSV export of every reading
• Full stats — 90-day average, morning vs evening, weekly table,
  highest/lowest
• Backup & restore — every profile and session, in a plain file you own

Built by Mergify Studios. One person, one price, no games: the
subscription trackers charge you every week forever; PressureOnce
charges ninety-nine cents once — and the log itself is free.

## Keywords (100 chars)
blood pressure log,bp diary,cuff readings,guided reading,home bp log,pressure log,bp record

## URLs
- **Privacy Policy URL:** https://mergifystudios.com/pressureonce/privacy.html
- **Support URL:** https://mergifystudios.com/ (fleet site; app page where published)

## App Privacy label
Data Not Collected — the app is fully on-device (localStorage only),
no accounts, no analytics, no tracking; readings never leave the
device. Declare "Data Not Collected" at submission.

## App Review Information
- **Sign-in required:** No.
- **Notes:** see the app's BUILD-RECORD-IOS.md for the bridge surface and
  the iOS cuts applied to the core (promo-code entry removed on iOS per
  the fleet ruling; the log and guided sessions are never paywalled;
  Pro is the $0.99 non-consumable `pro_unlock`). Log-only discipline:
  the app does not measure, diagnose, classify, or interpret readings
  and is not a medical device.
