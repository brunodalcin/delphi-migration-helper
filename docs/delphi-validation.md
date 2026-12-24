# Guide: validating in Delphi

**Done on 23 December 2026 in Delphi 13 Community Edition,** with the expected numbers in all four
runs. This guide is for repeating the validation.

## Which version to install

The plan was to use version 12. In August 2026 **Delphi 13 Community Edition** came out, and external
sources say that only the most recent free edition can be licensed
([yoDEV](https://www.yodev.dev/t/delphi-13-community-edition-el-tier-gratuito-salta-tres-versiones-de-una/4393?tl=en),
[Ideas Awakened](https://ideasawakened.com/post/delphi-community-edition-5000-revenue-limit-explained)).
Install the one that the official page offers. The projects were written to open in 12 and in 13, and the
result records the version of the compiler used (36 is 12, 37 is 13).

**License, according to those sources:** free use for one year, with a limit of US$ 5,000 of annual revenue.
The limit counts the revenue of the person or the company, not only that of the project. Read the official text
before accepting.

## Install

1. Open the [Community Edition page](https://www.embarcadero.com/products/delphi/starter) and
   register. Keep the license key, if one is sent.
2. Run the installer and enter the key when it asks.
3. When choosing platforms, tick **Windows 32-bit** and **Windows 64-bit**. Android, iOS, macOS and
   Linux are not needed.
4. Open Delphi once to finish the registration.

## Run

There are two projects in the `delphi` folder, each run in 32 and 64 bits:

| Project | Code | Win32 | Win64 |
|---|---|---|---|
| `Migrated.dproj` | Migrated | 20 of 20 | 20 of 20 |
| `Legacy.dproj` | Old, unchanged | 5 of 20 | 0 of 20, with 1 skipped |

The numbers were the same in Free Pascal and in Delphi 13. What matters in `Migrated` is getting 20 of 20. In `Legacy`,
failing in 64 bits is expected, and confirms that the traps are real. In 32 bits the number may
vary.

For each project:

1. Open it with **File > Open Project**. If Delphi offers to upgrade the project, accept.
2. In the projects panel, under **Target Platforms**, double-click **Windows 32-bit**.
3. Compile with **Shift+F9** and run without the debugger with **Ctrl+Shift+F9**.
4. Wait for the message `Press Enter to close` and press Enter.
5. Repeat with **Windows 64-bit**.

If Delphi asks whether to save the project when closing, you can answer no.

Each run writes a file in `delphi/results`, for example `Migrated-Win64.txt`. At the end there should
be four. If a project does not compile, copy the messages from the **Messages** panel: a compilation
error is also a result of the study.

## If the project does not open

The `.dproj` files opened in Delphi 13, but were not tested in 12. If one of them does not open, delete it and
open the `.dpr` with the same name: Delphi creates another. Then right-click **Target
Platforms**, choose **Add Platform** and add Windows 64-bit.

## What this proves

- It proves that the 20 solutions compile and behave correctly in the Delphi used.
- It proves nothing about screens or real systems. That is the next stage.
- In case `h10`, Free Pascal also detects writes past the end of the block. In Delphi, the test does not
  make that check.
