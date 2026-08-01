# Sauti ya Afya (Voice of Health)

A health-reporting prototype built for the **Meru University Science Innovators Club Hack Night** (theme: *Hack for Health*).

People describe their symptoms in a voice note or a text message, in Swahili or English. An AI assistant gives a short, safe reply and, at the same time, logs an **anonymous** report. A dashboard map shows where reports are coming from, so health officers can spot a possible outbreak early.

> **Status:** working prototype. The Telegram bot (backend) is done. The Flutter dashboard is in progress.
> **Not a medical tool.** It does not diagnose. It gives general information and points people to professional care. All demo data is synthetic.

## How it works

```
Voice note or text (Telegram)
        |
        v
   Python bot  ---->  Gemini: understands the message, extracts symptoms,
        |             age group, town and urgency as JSON, and writes a short reply
        |
        +--> replies to the user, in ONE language (Swahili or English)
        |
        +--> saves an anonymous report to Supabase
                      |
                      v
          Flutter Web dashboard (map and alerts)
```

- **Voice and text:** voice notes go straight to Gemini, so no separate transcription step is needed.
- **One language per reply:** the bot detects whether the user wrote in Swahili (including Sheng) or English and answers only in that language.
- **Reports are saved only when** the message contains symptoms and a town the bot recognises (see `bot/areas.py`).

## Privacy by design

- Reports store **no** name, phone number, Telegram ID, or original message.
- Location is **town level only**, with a small random offset on each pin.
- Reports are marked `is_synthetic` while the project is in demo mode.
- Use made-up data only. Do not send real patient information.

## Safety behaviour

- **Fixed symptom list:** the AI must pick symptoms from a fixed vocabulary (`bot/symptoms.py`), and the code cleans up spellings. This keeps reports comparable, so counting similar reports works.
- **Emergencies:** for urgent cases (for example a snake bite or heavy bleeding) the bot tells the user to go to a health facility or call 999 or 112, and does not ask them to resend their message.
- **Emotional distress:** if a message shows distress or thoughts of self-harm, the bot replies with a fixed, caring message that includes Befrienders Kenya's number and the emergency numbers. These messages are never saved as health reports.
- **Off-topic messages** get a polite reply and are never saved.
- **No medicine names or doses** are given.
- **Limits:** text length and voice note length are capped, and a rate limit protects the AI quota.
- **Unsupported messages** (photos, stickers, files) get a short reply asking for a voice note or text. The bot ignores group chats.

## Tech stack

| Part | Tool |
|---|---|
| Channel | Telegram bot (`python-telegram-bot`). WhatsApp is the planned production channel. |
| AI | Google Gemini API (`google-genai`) with structured JSON output |
| Database | Supabase (Postgres, realtime) |
| Dashboard | Flutter Web with `flutter_map` and `supabase_flutter` |
| Language | Python 3.10+ for the bot, Dart for the dashboard |

## Project structure

```
sauti-ya-afya/
  bot/
    main.py           Telegram bot: voice and text, Gemini call, saving reports
    areas.py          Known towns with approximate coordinates
    symptoms.py       Fixed symptom vocabulary and normalizer
    ratelimit.py      Small in-memory rate limiter
    test_pipeline.py  Runs test messages and recordings through the AI, without Telegram
  dashboard/        Flutter Web dashboard (in progress)
  requirements.txt  Python dependencies
  DEMO_CHECKLIST.md Checklist for the demo night
  README.md
```

## Setup

### 1. Accounts and keys you need
- A Telegram bot token (from **@BotFather**)
- A Supabase project (URL, publishable key, secret key)
- A Gemini API key (from Google AI Studio)

### 2. Environment file
Create a file named `.env` in the project root. It is listed in `.gitignore`, so it is never uploaded. Never commit it.

```
TELEGRAM_BOT_TOKEN=
SUPABASE_URL=
SUPABASE_PUBLISHABLE_KEY=
SUPABASE_SECRET_KEY=
GEMINI_API_KEY=
```

Optional settings:

```
GEMINI_MODEL=gemini-3.5-flash-lite
GEMINI_FALLBACK_MODEL=gemini-3.6-flash
GEMINI_TIMEOUT_SECONDS=20
DEFAULT_LANGUAGE=en
MARK_AS_SYNTHETIC=true
RATE_LIMIT_PER_MINUTE=6
GLOBAL_LIMIT_PER_MINUTE=20
MAX_TEXT_CHARS=600
```

- `DEFAULT_LANGUAGE` is used for fixed messages before the bot knows the user's language (`en` or `sw`).
- The rate limits protect the free AI quota: messages per chat per minute, and messages overall per minute. Check your own limits in Google AI Studio and adjust.
- Model names change often. If one is slow or busy, pick another from Google AI Studio.

### 3. Database table
In the Supabase **SQL Editor**, run:

```sql
create table reports (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  input_type text not null check (input_type in ('voice', 'text')),
  symptoms text[] not null default '{}',
  age_group text,
  area text,
  latitude double precision,
  longitude double precision,
  urgency text check (urgency in ('low', 'medium', 'high')),
  is_synthetic boolean not null default false
);

alter table reports enable row level security;

create policy "dashboard can read reports"
  on reports for select to anon using (true);

alter publication supabase_realtime add table reports;
```

The bot writes with the secret key. The dashboard reads with the publishable key only. **The secret key must never be put in the Flutter app.**

### 4. Run the bot (Windows PowerShell)

```
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
python bot/main.py
```

Then open your bot in Telegram, send `/start`, and try a voice note or text such as:
`Mtoto wangu ana homa na anatapika. Tuko Meru.`

Only one copy of the bot can run at a time. A second copy causes a "Conflict" error.

### 5. Run the dashboard
The dashboard lives in `dashboard/` and is still being built.

```
cd dashboard
flutter run -d chrome
```

## Testing the AI pipeline

Run the built-in test messages (Swahili, English, Sheng, no town, emergencies, distress, off-topic) and any recordings in `test_audio/` without using Telegram:

```
python bot/test_pipeline.py
```

Add `--texts` or `--audio` to run only one part. Nothing is saved to Supabase unless you add `--save`. Read the output yourself: AI answers can vary between runs.

## Roadmap
- [x] Telegram bot for voice and text
- [x] Symptom extraction and safe one-language replies
- [x] Fixed symptom vocabulary
- [x] Emergency, distress and off-topic handling
- [x] Rate limits, input limits and unsupported message handling
- [x] More towns around Meru, Tharaka-Nithi, Embu and Taita-Taveta
- [x] Anonymous reports saved to Supabase
- [ ] Flutter dashboard with a live map of reports
- [ ] Cluster alert (for example, 5 or more similar reports in one area within 72 hours)
- [ ] Synthetic data generator for demos
- [ ] WhatsApp channel
- [ ] Voice replies

## Limitations
- Speech understanding in Swahili and Sheng is not perfect, and the assistant can make mistakes.
- It gives general information only and does not replace a health professional.
- Real use would need partnership with health authorities, a data protection review, and proper consent.
- Free-tier AI limits apply, and the service can be slow or briefly unavailable.

## Built for
Meru University Science Innovators Club, **Hack Night**, Friday 4 December 2026, Innovation Centre.