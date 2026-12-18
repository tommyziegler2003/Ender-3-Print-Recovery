# Ender-3 Print Recovery Wizard

A free, open-source Windows PowerShell utility designed to help recover failed 3D prints without starting over.

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Windows-blue)]()
[![Status](https://img.shields.io/badge/Status-Beta-orange)]()

## Overview

Ever had a long 3D print fail because of a clogged nozzle or interrupted extrusion?

This recovery wizard simplifies the process of generating recovery G-code, potentially saving hours of printing and wasted filament.

## Features

- Easy-to-use graphical interface
- Step-by-step recovery instructions
- Automatic Z-height calculation
- Automatic G-code layer detection
- Recovery G-code generation
- Progress indicators
- Default 250 mm Ender-3 build height
- Preserves the original G-code file
- Free and open-source
- No subscription required

## Requirements

- Windows 10 or Windows 11
- Windows PowerShell 5.1
- Original G-code file
- Partially completed print still attached to the build plate
- Compatible Ender-3 printer and G-code

## Download

Download `Ender-Recovery.ps1` from this repository.

## Getting Started

1. Download the PowerShell script.
2. Open Windows PowerShell.
3. Run the following command:

```powershell
powershell.exe -STA -ExecutionPolicy Bypass -File "$env:USERPROFILE\Downloads\Ender-Recovery.ps1"
```

4. Follow the on-screen instructions.
5. Review the generated recovery G-code.
6. Transfer the recovery file to your printer.
7. Carefully supervise the recovery process.

## Compatibility

Designed primarily for the original Creality Ender-3 using Cura and Marlin-style G-code.

Other printers, slicers, and firmware configurations have not been fully tested.

## Safety Warning

This software is currently in beta.

Always review generated G-code before printing. Incorrect measurements or incompatible firmware may cause printer collisions, damage, or failed recovery.

Never leave your printer unattended during the recovery process.

Recovery is not guaranteed. Use this software at your own risk.

## Support the Project

Did this tool help save your print, time, or filament?

This software is completely free. If you found it helpful, consider supporting future development with an optional donation.

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/tommyz23)

## Feedback and Contributions

Suggestions, bug reports, and contributions are welcome!

Please use the GitHub Issues section to report problems or request new features.

## License

Released under the MIT License.

## Author

Developed by Tommy Ziegler.

Software Engineer | Technology Enthusiast | 3D Printing Hobbyist

Built to solve real-world problems, one project at a time.
