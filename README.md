# Fattybear's Scripts

Personal automation scripts for reminders, email/invoice checks, calendar, and daily reports.

## Reminders & Scheduling

### reminder.sh

Schedule prompts delivered via Telegram using systemd timers + the telepi prompt inbox.

```bash
reminder.sh add -d 30m "Take a break"
reminder.sh add -t "2026-12-04 08:00" "Standup meeting"
reminder.sh list
reminder.sh remove <id>
```

Duration suffixes: `s` (seconds), `m` (minutes), `h` (hours), `d` (days).

### daily_reminder.py

Consolidated daily reminder: active tasks, upcoming calendar events, invoice check, and llama.cpp commits.

```bash
python3 daily_reminder.py
```

### daily_report.py

Lighter-weight daily report combining todos, calendar, invoices, and llama.cpp commits.

```bash
python3 daily_report.py
```

## Email & Invoices

### check_invoices.py

Check IMAP inbox for invoice-related emails from the last 30 days.

```bash
python3 check_invoices.py
```

### check_all_invoices.py

Same as above but with no date limit — scans all emails with invoice/lasku in subject.

```bash
python3 check_all_invoices.py
```

### imap_search.py

Reusable IMAP search helper for searching any mailbox by keyword, subject, and date range.

```bash
python3 imap_search.py --mailbox "shared/odroid" --since "01-Oct-2025" --keyword "PhD"
python3 imap_search.py --mailbox "INBOX" --subject "invoice" --max 10
```

### imap_search_lasku.py

Search IMAP for emails containing 'lasku' in subject or body from the last 30 days.

```bash
python3 imap_search_lasku.py
```

### check_shared_invoices.py

Check the shared odroid mailbox for unread invoice/lasku emails.

```bash
python3 check_shared_invoices.py
```

### check_shared_all.py

Show all emails in the shared odroid mailbox.

```bash
python3 check_shared_all.py
```

### check_shared_debug.py

Debug script to check the shared odroid mailbox for a specific Torguard invoice.

```bash
python3 check_shared_debug.py
```

### check_unread.py

List unread emails in the inbox.

```bash
python3 check_unread.py
```

### check_unread_full.py

List unread emails with full details (sender, subject, date, body preview).

```bash
python3 check_unread_full.py
```

### fetch_unread_emails.py

Fetch and print unread emails from the IMAP server.

```bash
python3 fetch_unread_emails.py
```

## Calendar

### check_calendar.py

Check calendar events for the upcoming week via CalDAV.

```bash
python3 check_calendar.py
```

## llama.cpp Tracking

### llama_commits.py

Fetch and summarize commits to llama.cpp from the last 24 hours.

```bash
python3 llama_commits.py
```

### fetch_llama_commits.py

Fetch raw llama.cpp commit data from GitHub (last 24h) as JSON.

```bash
python3 fetch_llama_commits.py
```

## Utilities

### credentials.py

Shared module that loads credentials from `/var/run/secrets/avnerus-credentials`.

```python
from credentials import creds
imap_user = creds['IMAP_USER']
```

### debug_envelope.py

Debug script for inspecting IMAP envelope headers in the shared mailbox.

```bash
python3 debug_envelope.py
```
