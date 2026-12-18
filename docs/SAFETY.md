# Safety and responsible testing

Custom ROM development can erase data, disable hardware, or make a device unbootable. A bootloader unlock may wipe the phone. Incorrect images can cause persistent damage.

## Rules
- No flashing instructions until the exact device variant, firmware, partition layout, image compatibility, and recovery path are verified.
- Never test an image on a daily-use device without a complete, verified backup and a realistic restoration method.
- Do not relock a bootloader with modified partitions.
- Do not share images of uncertain origin or files intended for another model.
- Do not publish personal identifiers, account data, modem calibration data, or security-sensitive device dumps.

## Project status
This repository is research documentation only. It does not provide a flashable build and does not claim that any Android 13 or later GSI is compatible with XT2055-2.
