# JobMate AI — Android Chrome Testing Checklist

**App:** https://princelabz.github.io/jobmate-ai/
**Phone:** your own Android phone, Chrome browser
**Time needed:** about 15 minutes

Do these in order. Tick each one as you go. If anything fails, note the exact
error message on screen and tell me — do not retry more than twice.

## Before you start

- [ ] Open Chrome on your phone (not the Muse preview, not another browser).
- [ ] Go to https://princelabz.github.io/jobmate-ai/
- [ ] The app opens on the onboarding screen ("Discover jobs that fit you").

## 1. Sign up (fresh account)

- [ ] Tap **Skip** on onboarding.
- [ ] On the login screen tap **Create one**.
- [ ] Enter your name, email and a password (6+ characters).
- [ ] Tap **Create Account**.
- [ ] Check your email inbox and tap the confirmation link.
- [ ] The link opens the app itself (not a 404 page).
- [ ] After confirming, sign in with the same email and password.
- [ ] You land on **Set up your profile** (step 1), with all fields blank.

## 2. Profile setup

- [ ] Fill in your name, headline, education, experience (0), expected salary.
- [ ] Pick at least one skill (e.g. Python), one role (e.g. Data Analyst)
      and one location (e.g. Mumbai).
- [ ] Tap **Continue**.
- [ ] You land on **Upload your resume**.

## 3. Resume upload

- [ ] Tap **Pick PDF** and choose your resume PDF (under 5 MB).
- [ ] The file name shows on the screen.
- [ ] Tap **Analyse My Resume**.
- [ ] The app moves on without an error (analysis itself comes in Phase 3).

## 4. Home screen (layout check)

- [ ] The Home screen shows: greeting, search bar, Applications /
      Interviews / Offers cards, AI Career Assistant card, job listings.
- [ ] Nothing is cut off at the right edge, no yellow/black striped bars.

## 5. Profile page (the Phase 2 fix)

- [ ] Tap the **Profile** tab at the bottom.
- [ ] Your name, headline and email show at the top.
- [ ] **Preferred roles** shows the role you picked (e.g. Data Analyst).
- [ ] **Preferred locations** shows the location you picked (e.g. Mumbai).
- [ ] **Resume uploaded: <your file name> — tap to view** shows your file.
- [ ] Tap the resume line — the PDF opens in the browser/PDF viewer.
- [ ] Go back to the app: you are still signed in.

## 6. Session check

- [ ] Close Chrome completely (swipe it away from recent apps).
- [ ] Reopen Chrome to the same link.
- [ ] You are still signed in — no login screen.

## 7. Sign out and sign back in

- [ ] On the Profile screen, open **Settings** and sign out.
- [ ] Sign in again with the same email and password.
- [ ] Your profile (skills, roles, locations, resume name) is still there.

## 8. Password reset (only after SMTP is configured)

- [ ] On the login screen tap **Forgot password?**
- [ ] Enter your email and submit.
- [ ] The reset email arrives in your inbox within a few minutes.
- [ ] Tap the link in the email — it opens the app's reset screen.
- [ ] Set a new password, then sign in with it.

## Report back

For each section, tell me: **Pass** or **Fail + the exact message on screen**.
The two things that decide Phase 2 complete are: this whole list passing,
and the password-reset test passing after SMTP is set up.
