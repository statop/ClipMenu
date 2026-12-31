ClipMenu
========
A clipboard manager for Mac OS X.

**New ClipMenu, completely rebuilt using Swift language, is now under development. Further information is coming soon!**

![ClipMenu](./screenshot.jpg)

## Distribution

If you distribute derived work, especially in the Mac App Store, I ask you to follow two rules:

1. **Don't use "ClipMenu" as your product name.**
2. **Follow the MIT license terms.**

Thank you for your cooperation.

Target environments
-------------------

* Mac OS X 10.5 - 10.6
* Xcode 3.2
* Manual reference counting

Building for Apple silicon
--------------------------
`script/build-arm64.sh` builds `build/ClipMenu.app` for macOS 13 or later. It needs only the Command Line Tools and Python 3, not Xcode or the libraries below: `Compat` has small replacements for ShortcutRecorder, BWToolkit and Sparkle (automatic updates are disabled).

To delete a clip, click the X on its row in the menu, or highlight it and press Command-Delete. It is also removed from the history file when the menu closes.

Dependencies
------------
The source code is dependent on some libraries. You have to download and install them if you want to compile, run, or test the source code.

* [PTHotKey](http://www.rogueamoeba.com/utm/posts/Random/Homegrown_Developer_Tools-2004-07-14-12-00) by Quentin D. Carnicelli
* [Shortcut Recorder](http://code.google.com/p/shortcutrecorder/) by contributors to ShortcutRecorder
* [Sparkle](http://sparkle.andymatuschak.org/) by Andy Matuschak
* [DBPrefsWindowController](http://www.mere-mortal-software.com/blog/sourcecode.php) by Dave Batton
* [Google Toolbox for Mac](http://code.google.com/p/google-toolbox-for-mac/) by Google Inc.
* [BWToolkit](http://www.brandonwalkin.com/bwtoolkit/) by Brandon Walkin

Author
------

Naotaka Morimoto ([@naotakaM](http://twitter.com/naotakaM))

License
-------
ClipMenu is available under the MIT license. See the LICENSE file for more info.

Icons are copyrighted by their respective authors.
