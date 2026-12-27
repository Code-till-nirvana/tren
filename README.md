<div align="center">

<img src="docs/readme/banner.jpg" alt="TREN — Train. Evolve. Become." width="860" />

<br/>

<img src="assets/icon/tren-logo-exact.png" width="96" alt="TREN" />

# TREN

A free, offline gym log for Android.<br/>
Tap the muscles you want to train, log your sets, and watch your numbers go up.

<br/>

<p>
  <img alt="Android 7.0+" src="https://img.shields.io/badge/Android-7.0%2B-873F50?style=flat&logo=android&logoColor=white" />
  <img alt="License GPLv3" src="https://img.shields.io/badge/Code-GPLv3-8E2C48?style=flat&logo=gnu&logoColor=white" />
  <img alt="Art CC BY-SA 4.0" src="https://img.shields.io/badge/Art-CC%20BY--SA%204.0-5C3A45?style=flat&logo=creativecommons&logoColor=white" />
  <a href="https://github.com/Code-till-nirvana/tren/stargazers"><img alt="Stars" src="https://img.shields.io/github/stars/Code-till-nirvana/tren?style=flat&color=D06B86&labelColor=0B0A0D&logo=github" /></a>
  <a href="https://github.com/Code-till-nirvana/tren/releases"><img alt="Downloads" src="https://img.shields.io/github/downloads/Code-till-nirvana/tren/total?style=flat&color=D06B86&labelColor=0B0A0D&logo=github&label=downloads" /></a>
</p>

<br/>

<img src="docs/readme/screens/01-home.png" width="185" alt="Today" />
&nbsp;
<img src="docs/readme/screens/02-start.png" width="185" alt="Start workout" />
&nbsp;
<img src="docs/readme/screens/03-exercises.png" width="185" alt="Exercises" />
&nbsp;
<img src="docs/readme/screens/04-progress.png" width="185" alt="Progress" />

<sub><b>Home</b> &nbsp;·&nbsp; <b>Start Workout</b> &nbsp;·&nbsp; <b>Exercise Library</b> &nbsp;·&nbsp; <b>Progress</b></sub>

<details>
<summary><sub><b>More screens</b>, profile &amp; medals view</sub></summary>
<br/>

<img src="docs/readme/screens/05-profile.png" width="215" alt="Profile & Medals" />

<sub><b>Profile &amp; Medals</b></sub>

</details>

</div>

---

## What it does

<table>
<tr>
<td width="50%" valign="top">

### Training

- Pick muscles on a **body map** or start from saved routines
- Reps, weight, duration/distance, and a **rest timer** with custom alarm sounds
- Warm-up, drop, failure, rest-pause, and **cluster sets**, with RPE or RIR
- **Supersets**, **circuit mode**, ladder sets, and **plates per side**
- **Routines**, weekly fixed/rotation plans, and rest days that keep your streak
- **Progression** rules per exercise and built-in **split/plan generator**

</td>
<td width="50%" valign="top">

### Progress

- Volume, streaks, weekly goal, and **personal records** across rep ranges
- **Strength curves** with estimated 1RM and strength-to-bodyweight tracking
- An **activity heatmap** and trained-muscle timeline
- **Monthly recaps** and shareable workout cards &amp; stickers
- **Progress photos** with side-by-side comparison
- Bodyweight and **12 body measurements** (plus custom measurements) with reminders
- Levels, **medals**, and achievements

</td>
</tr>
<tr>
<td width="50%" valign="top">

### Exercises and tools

- **469 exercises** with illustrated form previews and step-by-step cues
- Filter by muscle, equipment, level, or favourites — or add **your own**
- Attach **your own photo, GIF, or video** to any exercise
- **Places**: save your gym's equipment so workouts fit what you have
- **Recovery** timers (sauna, cold plunge, contrast, guided breathing)
- **Training journal** (notes &amp; folders), **Gym Pass** barcode/QR wallet, **9 calculators**, **5 home widgets**, **2 Quick Settings tiles**, and an **NFC tag** launcher

</td>
<td width="50%" valign="top">

### Your data

- **CSV**, **PDF**, and full **ZIP backup** export &amp; restore
- Import workouts from **Hevy**, **Strong**, **Lyfta**, **Fitbod**, **Liftosaur**, **StrongLifts**, **JEFIT**, **FitNotes**, or **openGym**
- **100% offline**: no account, no ads, no analytics, no internet permission
- **21 languages**, AMOLED black default theme (plus dark &amp; light), `kg` or `lb`
- Delete all local data cleanly in one tap

</td>
</tr>
</table>

---

## Privacy

TREN does **not** request Android's `INTERNET` permission and explicitly removes `ACCESS_NETWORK_STATE`, so your workout history, body stats, and photos never leave your device. Permissions are only used for local notifications/rest alarms, vibration, NFC workout tags, and Android home-screen widgets/tiles.

## Download

Get the latest Android APK from [GitHub Releases](https://github.com/Code-till-nirvana/tren/releases/latest) (or Uptodown once published).

| Platform | Status |
|---|---|
| Android 7.0+ | Supported (`arm64-v8a`, `armeabi-v7a`, `x86_64`) |

## Build from source

```bash
git clone https://github.com/Code-till-nirvana/tren.git
cd tren
flutter pub get
flutter build apk --release
```

The release APK will be generated at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Contributing

Bug reports, ideas, and pull requests are welcome. Please keep everything offline-first and preserve existing local user data.

## License

The source code is licensed under [GPL-3.0](LICENSE), with one [additional term](ADDITIONAL_TERMS.md) under Section 7(b) requiring attribution: `"Based on GymMane by InlitX"`. Exercise illustrations come from [Workout Guide](https://github.com/bryllim/workout-guide), [Everkinetic](https://github.com/everkinetic/data), and [Open Exercise Art](https://github.com/AlexMollard/Open-Exercise-Art) under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). The Nunito font uses the SIL Open Font License. See [CREDITS.md](CREDITS.md) for full details.
