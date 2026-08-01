# Demo checklist: Hack Night, Friday 4 December 2026

Venue: Innovation Centre, 6:30PM to 6:30AM. Tick items off as you go.

## Two days before
- [ ] Run `python bot/test_pipeline.py` and read every result. Fix anything wrong.
- [ ] Record the Swahili test voice notes into `test_audio/` and run `python bot/test_pipeline.py --audio`.
- [ ] Open your Supabase project in the browser once. Free projects can be paused when unused, so wake it up now, not on the night.
- [ ] Check your API limits in Google AI Studio. If a model is slow, put a faster one in `GEMINI_MODEL` in `.env`.
- [ ] Check helpline numbers in `bot/main.py` (`distress` message) are still correct. Befrienders Kenya's own site and a directory listed different opening hours, so call or check before the demo.
- [ ] Ask a Swahili speaker to read the Swahili messages in `bot/main.py` and fix anything that sounds unnatural.
- [ ] In @BotFather, set a profile photo, a description and the commands (`/setuserpic`, `/setdescription`, `/setcommands`).
- [ ] Record a backup demo video of the whole flow working.

## The day before
- [ ] Charge the laptop and phone fully. Bring both chargers and a power strip.
- [ ] Stop the laptop from sleeping while plugged in. In PowerShell run:
  `powercfg /change standby-timeout-ac 0`
  `powercfg /change monitor-timeout-ac 60`
  and in Settings, set the lid-close action to "Do nothing".
- [ ] Turn on your phone hotspot once and check that the laptop can use it. Check that you have enough data.
- [ ] Clear the test rows from Supabase, then load the synthetic demo data (the dashboard work comes first).
- [ ] Pull the latest code and confirm `git status` is clean. Never commit `.env`.
- [ ] Do a full rehearsal of the pitch with a timer.

## When you arrive
- [ ] Plug in the charger. Close apps you do not need.
- [ ] Connect to Wi-Fi, and keep the phone hotspot ready as a backup.
- [ ] Make sure only ONE copy of the bot is running: `Get-Process python` should show nothing before you start it.
- [ ] Activate the environment and start the bot: `python bot/main.py`.
- [ ] Send a test text and a test voice note from Telegram and check that both get a reply and a row appears.
- [ ] Open the dashboard in the browser and check that the map loads.
- [ ] Keep the backup demo video open in another window.

## During the demo
- [ ] Say upfront: the data is synthetic, the bot gives general information only, and it is not a doctor.
- [ ] Use the same short Swahili voice note you rehearsed. Speak clearly and keep it under 15 seconds.
- [ ] Show the reply in Telegram, then the new pin on the map.
- [ ] If the AI is slow: switch `GEMINI_MODEL` to `gemini-3.5-flash-lite`, restart the bot, or play the backup video.
- [ ] If Wi-Fi fails: switch to the hotspot and restart the bot.
- [ ] Be ready to explain privacy: no name, phone number, Telegram ID or message is stored, only symptoms and the town.
- [ ] Have a one-line answer ready for "why Telegram?": the AI part works the same on any channel, and WhatsApp is the production target.

## Useful commands
```
.\.venv\Scripts\Activate.ps1      # turn on the Python environment
python bot/main.py                # start the bot (Ctrl+C stops it)
python bot/test_pipeline.py       # run the test cases
Get-Process python                # check no other copy of the bot is running
```