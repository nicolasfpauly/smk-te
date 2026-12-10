# SMK-TE / OPEN — Codex instructions

## Phase 1 only: pristine Elite baseline

The original firmware and matching SDK are publicly available at https://github.com/m-vave/smk37_open/tree/b2d6bcbcd724adb13bcf85e44cfa16bb2c8153a8. The workspace source is fetched by `sh scripts/fetch-upstream.sh` during a network-enabled Codex setup, or automatically by Windows CI. Never substitute snippets for the upstream SDK.

1. Review README.md, scripts/build-baseline.ps1 and .github/workflows/baseline-elite.yml. On Linux, use the source fetch script for inspection; do not try to compile PI32v2 with a generic compiler.
2. Reproduce the unmodified upstream OPEN V01 Elite using Windows x64 and official JieLi Windows 2.5.3, PI32v2 clang 4.0.1 r3. The source revision is fixed at b2d6bcbcd724adb13bcf85e44cfa16bb2c8153a8. Use GitHub Actions; do not require Docker or Windows on the owner's Mac.
3. Provision the compiler from the official versioned installer. 7-Zip extraction is an untested hypothesis. If it fails, report exact diagnostics and obtain an exact matching extracted toolchain. Do not execute an unverified installer, bypass any of the 22 toolchain file hashes, SDK manifest, ABI, heap, SRAM or flash checks, or modify official build code to suppress a failure. Disable git autocrlf for the upstream checkout.
4. Pass only if the official -FirmwareOnly build freshly produces SMK37_ELITE_OPEN.fwsc, the official firmware/package reports pass, and the ELF and firmware hashes and source revision are recorded. Never use a copied stock recovery file as a result. Report actual run URL/status, firmware SHA256, byte size, heap, flash checks or exact failure. A queued run is not a successful build.
5. No device access, flashing, bootloader changes, custom overlay or release. Stop after phase 1. The repo is public at initialization: keep unreleased project code, fonts and design materials out; upload only non-sensitive diagnostics, not binaries or SDK archives, while public. Private firmware artifacts must contain matching source and applicable notices.
6. Do not alter nicolasfpauly/smk-101. Do not claim hardware validation from build checks.

## Phase 2 (blocked until baseline passes and is reviewed)

Import the existing TE CONTROL prototype and design assets only after the repository is private and the baseline has been reviewed. Preserve OPEN engines outside CONTROL. The current task is not phase 2.
