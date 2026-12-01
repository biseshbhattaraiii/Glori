# Security Policy

## Supported versions

Only the latest release gets security fixes.

## What Glori can access

Glori makes no network connections. It asks macOS for:

- **Screen & System Audio Recording**, only when you start a Rapid Take.
- **Microphone**, only when you start a Rapid Take, to record your voice.

It also reads the position and size of on-screen windows (not their contents) to keep the active app clear in Focus mode. Recordings are saved to `~/Movies/Glori/Rapid Takes/` and never leave your Mac.

## Reporting a vulnerability

Please do not open a public issue for security problems.

Use GitHub's private reporting instead: go to the **Security** tab of this repository and click **Report a vulnerability**. Include steps to reproduce, the macOS version, and the Glori version.

You should get a reply within 7 days. Once a fix ships we will credit you in the release notes unless you ask us not to.
