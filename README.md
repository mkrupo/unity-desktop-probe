# Unity desktop probe

Launch a Windows Unity player from WSL, collect a separate startup log for each run, and encode rendered PNG frames into an MP4. The launch probe reports when it detects Unity initialization and a window from the process it started.

## Probe from WSL

Use a Windows executable you are authorized to run. The launch script uses Windows PowerShell, and the optional frame encoder uses FFmpeg in WSL.

```bash
probe="$(wslpath -w "$PWD/tools/Probe-Desktop.ps1")"
player="$(wslpath -w '/mnt/d/Example/Example.exe')"
powershell.exe -NoProfile -File "$probe" -GameExe "$player"
```

By default, the script checks the path and prints the proposed Unity arguments. Add `-Launch` to open a 1280 × 720 window. Use `-KeepOpen` to leave it running for inspection. Use `-Play` to click the legacy configuration dialog's Play button. If the dialog uses a different title or button label, pass `-ConfigurationTitle` or `-PlayButtonText`.

Use `-DisableLegacyVr` to request Unity's legacy `-vrmode none` option. A player can still attempt to initialize its VR runtime or require tracking for its own controls. Use the player's logs and visible output to verify behavior. A launcher that hands off to another process needs separate verification because the probe follows the process it starts. [Unity legacy VR documentation](https://docs.unity3d.com/2018.2/Documentation/Manual/VROverview.html) · [Microsoft WSL interoperability](https://learn.microsoft.com/en-us/windows/wsl/interop)

## Encode rendered frames

Put a contiguous sequence of already rendered PNGs in a single directory, with filenames starting at `frame-0000.png`. Pass the capture rate as the last argument. The resulting MP4 contains video only.

```bash
bash tools/encode-frames.sh /path/to/frames artifacts/preview.mp4 15
```

The encoder uses the PNGs as input, so it can also work with frames generated directly by a game engine or with synthetic test frames. The `artifacts/` and `local/` directories are ignored by Git.
