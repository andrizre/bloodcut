# BloodCut — editor video berbahasa Blood di atas FFmpeg

Aplikasi editing video CLI yang ditulis dalam bahasa **Blood**
([anomalyco/blood](https://github.com/anomalyco/blood), terpasang v0.0.26),
mengikuti alur **ffmpeg-skill** ([kajisho5/ffmpeg-skill](https://github.com/kajisho5/ffmpeg-skill),
dibaca pada commit `5fe8167`): *probe dulu → satu panggilan `edit` untuk semua
keinginan → file hasil dibuka lagi dan diukur sebelum dilaporkan.*

Sumber tidak pernah ditimpa. Output yang sudah ada hanya diganti dengan
`--overwrite`. Setiap hasil video dipaksa `setsar=1` dan ditag bt709
(space/primaries/transfer), lalu diverifikasi dengan ffprobe: dimensi,
durasi, SAR, warna, dan keberadaan audio dilaporkan apa adanya, termasuk
peringatan (`!`) bila ada yang tidak beres.

![BloodCut GUI](samples/gui.png)

## GUI (pkg/ui)

```bash
./bloodcut-gui                 # jendela native Blood pkg/ui
./bloodcut-gui video.mp4 hasil.mp4
./bloodcut-gui --selftest      # tanpa jendela: perintah contoh + doctor engine
```

Form-nya: input/output, potong dari–sampai, bentuk frame
(Asli/9:16/1:1/4:5/16:9), judul, captions .srt, musik, switch
bars/buang jeda/bersihkan suara/loudness -14/tanpa suara/timpa output,
tombol Probe, Edit sekarang, dan Dry-run, plus pratinjau perintah dan log
verifikasi hasil. GUI tidak mengedit sendiri — ia menjalankan binary
`bloodcut` yang sama (dicari dari `BLOODCUT_BIN`, `./bloodcut`,
`../bloodcut`, `~/.local/bin/bloodcut`, lalu PATH), jadi hasil GUI dan CLI
identik. Selama encode jendela bisa membeku; itu batas v1.

Di Linux jendela butuh display (Wayland/X11), renderer wgpu-native v29
(header di `/usr/local/include/webgpu`, `libwgpu_native.so` di
`/usr/local/lib`), driver Vulkan (GPU asli atau Mesa lavapipe), dan header
HarfBuzz/FreeType/Fontconfig saat build — tanpa itu binary tetap terbangun
tapi jendela menolak dibuka dengan pesan jelas, dan `--selftest` tetap jalan.

## Cara pakai CLI

```bash
bloodcut doctor
bloodcut probe talk.mp4
bloodcut check talk.mp4

# Satu panggilan, banyak keinginan (urutan bebas):
bloodcut edit talk.mp4 -o short.mp4 --from 0:10 --to 0:40 \
  --frame 9:16 --captions subs.srt --title "Judul" --lufs -14

# Preset platform (frame + loudness):
bloodcut edit talk.mp4 -o short.mp4 --for shorts --no-pauses

# Gabung klip, potong tiap klip dengan @awal-akhir:
bloodcut edit a.mp4 b.mp4@5-12 -o gabung.mp4 --frame 9:16 --crossfade 1

bloodcut look talk.mp4 -o kontak.jpg
bloodcut reverse klip.mp4 -o balik.mp4
bloodcut loop klip.mp4 -o loop.mp4 --times 3
bloodcut grid a.mp4 b.mp4 c.mp4 d.mp4 -o grid.mp4 --cols 2
bloodcut redact talk.mp4 -o sensor.mp4 --x 300 --y 400 --w 200 --h 80
```

Keinginan `edit` lengkap: `--from/--to/--first/--last`, `--frame 9:16|1:1|4:5|16:9`
(`--bars` untuk pad, tanpa itu crop tengah), `--size 1280x720|720p|50%`,
`--width`, `--for tiktok|shorts|reels|youtube|x|linkedin`, `--title`,
`--text "ANNA@1-4"`, `--captions file.srt`, `--logo logo.png [--logo-at …]`,
`--lufs`, `--gain`, `--clean`, `--no-pauses`, `--mute`, `--music lagu.mp3
[--music-volume 0.25]`, `--audio baru.wav`, `--speed`, `--fade/--fade-in/--fade-out`,
`--fps`, `--grayscale`, `--brightness/--contrast/--saturation` (persen),
`--flip h|v`, `--rotate 90|180|270`, `--smaller`, `--max-mb`, `--crf`,
`--crossfade`, `--dry-run` (cetak perintah ffmpeg-nya saja), `--overwrite`.
Output mengikuti ekstensi: mp4/mov/mkv/webm, gif, jpg/png (`--at 4`),
mp3/m4a/wav.

Catatan perilaku:

- `--captions` dengan `--from`/--speed: cue SRT digeser otomatis mengikuti
  potongan dan kecepatan; file gesernya ditulis di samping output
  (`<output>.bloodcut-captions.srt`) supaya bisa diperiksa.
- `--no-pauses`: jeda senyap ≥0,3 dtk di bawah −35 dB dideteksi, lalu
  video **dan** audio dipotong per segmen dan digabung lagi. Belum bisa
  digabung dengan `--captions`.
- Seek memakai sisi input (`-ss` sebelum `-i`) supaya fade tidak
  menghitamkan segmen.
- `redact`: ukur kotak dari frame resolusi penuh, jangan menebak dari
  thumbnail.

## Build dari sumber

Butuh Blood (Clang 16+ di Linux x86-64) dan FFmpeg di PATH.

```bash
curl -fsSL https://blood-lang.org/install.sh | sh   # verifikasi SHA-256 bawaan installer
export PATH="$HOME/.blood/bin:$PATH"
./build.sh        # blood test + check + lint + build -> ./bloodcut
./bloodcut doctor
```

Kode sumber: `app/main.blood` (CLI, ±1.850 baris, 9 tes) dan
`gui/main.blood` (GUI pkg/ui, ±400 baris, 5 tes termasuk render form
headless). Binary CLI ±690 KB; GUI ±1,7 MB plus library wgpu/HarfBuzz/
FreeType/Fontconfig di Linux.

## Batasan v1 (jujur)

- Blood masih **pre-alpha** (tanpa kompatibilitas sebelum 1.0); pin versi
  toolchain yang dipakai build (di sini 0.0.26).
- Belum ada: pelacakan wajah untuk crop vertikal (crop tengah/`--bars`
  saja), caption otomatis dari suara (Whisper), tone-map HDR bt2020→SDR
  (sumber HDR diperingatkan, belum diperbaiki), ducking musik otomatis
  (volume tetap), dan audio di `grid`. GUI v1 belum punya file picker,
  timeline, atau pratinjau video — path diketik/ditempel.
- `reverse` memuat seluruh klip ke memori — untuk klip pendek.
- Loudness satu lintasan (`loudnorm`), bukan dua lintasan terukur.

## Verifikasi yang sudah dijalankan (30 Des 2026)

`blood test` 9/9 lolos, `blood check` bersih, `blood lint` 0 temuan.
Uji nyata dengan footage sintetis 1280×720: edit vertikal + potong +
caption tergeser + judul + logo + loudness (1080×1920, SAR 1:1, DAR 9:16,
bt709 penuh, frame dicek visual), gabung concat & crossfade, no-pauses
6,0→4,0 dtk, look/reverse/loop/grid/redact, gif/frame/mp3, bars,
speed+fade+grayscale, musik, ganti audio, foto digabung jadi video,
`--max-mb`, `--dry-run`, guard overwrite, dan penolakan opsi asing.
Sampel hasil ada di `samples/short.mp4`. GUI diverifikasi render headless
(`samples/gui.png`), jendela asli di Xvfb + lavapipe, dan klik tombol Edit
sungguhan menghasilkan `hasil-gui.mp4` 1080×1920 terverifikasi.
