## Overview ##

**WARNING:** *This is a rather ancient project that was originally developed back in 2011 based on the Android 2.3 (Gingerbread) AOSP keyboard. While it still works as-is for many users, it would need some major rewrites to work with newer APIs, and some features such as language switching or popup keys don't work right on modern Android systems. I'm not currently planning on significant updates, and it's possible that it will stop working on modern devices or will no longer be updateable via the Google Play store due to minimum API level requirements. Play Store requires targeting API level 29 (Android 10), while the code was written for API level 9 (Android 2.3) from 2011.*

Are you missing the key layout you're used to from your computer when using an Android device? This software keyboard has separate number keys, punctuation in the usual places, and arrow keys. It is based on the AOSP Gingerbread soft keyboard, so it supports multitouch for the modifier keys.

This keyboard is especially useful if you use ConnectBot for SSH access. It provides working Tab/Ctrl/Esc keys, and the arrow keys are essential for devices such as the Xoom tablet or Nexus S that don't have a trackball or D-Pad.

The supported keyboard layouts include Armenian (Հայերեն), Arabic (العربية),
British (en\_GB), Bulgarian (български език), Czech (Čeština), Danish (dansk),
Carpalx English (language "en-CX"), Dvorak English (language "en-DV"), English
(QWERTY), Finnish (Suomi), French (Français, AZERTY), German (Deutsch, QWERTZ),
German Neo2 (Deutsch, language "de-NE"),
Greek (ελληνικά), Hebrew (עברית), Hungarian (Magyar), Italian (Italiano), Lao
(ພາສາລາວ), Norwegian (Norsk bokmål), Persian (فارسی), Portuguese (Português),
Romanian (Română), Russian (Русский), Russian phonetic (Русский, ru-rPH),
Serbian (Српски), Slovak (Slovenčina), Slovenian
(Slovenščina)/Bosnian/Croatian/Latin Serbian, Spanish (Español, Español
Latinoamérica), Swedish (Svenska), Tamil (தமிழ்), Thai (ไทย), Turkish (Türkçe),
and Ukrainian (українська мова).

To install, get **[Hacker's
Keyboard](https://play.google.com/store/apps/details?id=org.pocketworkstation.pckeyboard)**
from the Play Store, plus optional [dictionary
packs](https://play.google.com/store/apps/developer?id=Klaus+Weidner).

## Building ##

The build needs JDK 17 or newer and the Android SDK with platform 36, NDK
30.0.16248370 and CMake 3.22.1. Point `ANDROID_HOME` at the SDK, or set `sdk.dir`
in `local.properties`.

    ./gradlew :app:assembleDebug     # debug build, installs next to the release as "….hackerskeyboard.debug"
    ./build.sh                       # signed release APK in build/release/

`build.sh` asks for the keystore password on the terminal and signs the APK with
`apksigner`; the password is not stored and is not passed to Gradle. Run
`./build.sh --help` for the keystore, key alias and output options.

This version targets Android 16 (API 36) and still runs on Android 5.0 and later.
On square screens such as unfolded foldables the keyboard is split into two halves
for typing with both thumbs, with the space bar across the gap. See *Split keyboard
and foldable screens* in the settings.

Swiping right or left on the keyboard switches to the next or the previous keyboard
mode: 4-row, compact 5-row, full 5-row. The compact one only has the letters of US
QWERTY, so languages with other letters or another order of them, such as Russian or
German, skip it and get the full one instead. The mode is remembered for the app it was
chosen in, for example the full layout in a terminal even in portrait. Apps without
a remembered mode follow the settings, and switching back to the mode from the
settings forgets it. Swiping up shows or hides the extra top row: the digits on the
4-row keyboard, the function keys on the full one. The gestures can be changed in
*Gesture and key actions*.

## Additional resources ##

See the **[Release Notes](https://github.com/klausw/hackerskeyboard/wiki/ReleaseNotes)** for changes in the Play Store released versions.

Having problems? See the **[User's Guide](https://github.com/klausw/hackerskeyboard/wiki/UsersGuide)** and **[FAQ](https://github.com/klausw/hackerskeyboard/wiki/FrequentlyAskedQuestions)**, and check the [issue tracker](https://github.com/klausw/hackerskeyboard/issues) for known bugs or filing new ones.

Comments, requests, or contributions? Join the [discussion group](http://groups.google.com/group/hackerskeyboard/).

Application developers: see [the page about keyboard support in applications](https://github.com/klausw/hackerskeyboard/wiki/KeyboardSupportInApplications) if you want to enable the additional keys in your Android application, the same method also works for hardware USB or Bluetooth keyboards.

![hk-5row-en-s.png](hk-5row-en-s.png)
