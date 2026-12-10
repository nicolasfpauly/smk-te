# SMK-TE / OPEN

Phase 1: reproduce the unmodified official M-VAVE SMK37 OPEN V01 firmware for **SMK37 Elite** using the Windows x64 JieLi 2.5.3 toolchain. This repository is separate from SMK-101.

## Source of truth

- Upstream: https://github.com/m-vave/smk37_open
- Exact revision: `b2d6bcbcd724adb13bcf85e44cfa16bb2c8153a8`
- Official toolchain: https://jl-update.oss-cn-shenzhen.aliyuncs.com/2.5.3.exe

The upstream source and matching binary SDK are retrieved from that immutable Git revision into `upstream/`; they are not replaced by copied snippets or a different SDK. Run `sh scripts/fetch-upstream.sh` in a network-enabled setup environment to inspect the source locally. CI retrieves the same source automatically.

Read [AGENTS.md](AGENTS.md) before starting. The Windows Actions workflow performs a build-only baseline, never flashes a device, and does not apply the controller overlay. Installer extraction and native compilation must be validated by the actual runner.

This repository is currently public. Only public upstream build orchestration belongs here at this stage. The workflow does not upload firmware binaries or SDK archives on a public repository. Make the repository private before importing the private controller prototype/design assets or retrieving a full firmware artifact. No device validation is claimed.

Official sources and binary SDK retain their respective licenses and notices. Do not bypass SDK integrity checks or redistribute toolchains.
