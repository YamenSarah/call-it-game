# Test fonts

`NotoColorEmoji-subset.ttf` is Noto Color Emoji (SIL Open Font License 1.1,
https://github.com/googlefonts/noto-emoji) cut down to the glyphs goldens use, so the repo
doesn't carry the 10 MB original. `test/flutter_test_config.dart` loads it with Roboto and
Material Icons from the Flutter SDK.

Glyphs: ⬛ U+2B1B, 🟧 U+1F7E7, 🟩 U+1F7E9, 🟨 U+1F7E8, ❤️ U+2764 + U+FE0F, 🤍 U+1F90D, 🖤 U+1F5A4.

To add one, regenerate from the full font (Debian/Ubuntu package `fonts-noto-color-emoji`):

```bash
pip install fonttools
pyftsubset /usr/share/fonts/truetype/noto/NotoColorEmoji.ttf \
  --unicodes="U+2B1B,U+1F7E7,U+2764,U+FE0F,U+1F90D,U+1F7E9,U+1F7E8,U+1F5A4,<new>" \
  --output-file=app/test/fonts/NotoColorEmoji-subset.ttf
flutter test --tags golden --update-goldens
```
