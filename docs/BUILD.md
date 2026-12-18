# Build environment

## Current status

No build target or Android base has been selected. There are no verified device, kernel, or vendor source trees in this repository yet.

## Host prerequisites (to be finalized)

The eventual build environment will depend on the selected Android branch and upstream build documentation. Do not install a random set of packages or start a long build until the base is selected.

## Planned workflow

1. Verify device identity and stock firmware.
2. Select an Android base supported by the device's vendor interface and kernel.
3. Identify exact upstream source revisions and licenses.
4. Document host OS, packages, toolchain, environment variables, and build commands.
5. Build reproducibly and record the resulting artifact hashes.
6. Test on suitable hardware only after a verified recovery path exists.

## Build artifacts

Do not commit large generated images, proprietary blobs, signing keys, private certificates, or personal device dumps. Use release assets only when redistribution is permitted and the artifact has passed documented tests.
