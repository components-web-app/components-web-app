# Security policy

## Supported versions

Each major version gets security fixes for **three years from its first stable release** (for example, 2.x from the
release of 2.0.0). Fixes go into the latest release of that major version, so upgrade within it to receive them.

Until 2.0.0 is released, only the latest `2.0.0` prerelease of this template (and the `create-cwa` release with the
same version) gets security fixes. Older alphas are not patched: upgrade to the latest release.

The template, the API bundle and the Nuxt module are released together, and follow the same policy:
[Versions and support](https://cwa.rocks/getting-started/releases#versions-and-support).

Vulnerabilities in the API bundle or the Nuxt module can be reported the same way, on
[api-components-bundle](https://github.com/components-web-app/api-components-bundle) or
[cwa-nuxt-module](https://github.com/components-web-app/cwa-nuxt-module).

## Reporting a vulnerability

Please don't open a public issue, pull request or discussion for a security problem. Report it privately:

- on GitHub: **Security** tab → **Report a vulnerability** (private vulnerability reporting), or
- by email to **hello@cwa.rocks**.

Include:

- the version (template tag or `create-cwa` version, bundle and module versions),
- what is affected and how it could be exploited,
- steps to reproduce, or a proof of concept,
- any fix or mitigation you have in mind.

## What to expect

We aim to acknowledge a report, keep you updated while we look into it, and credit you when a fix is released, unless
you'd rather stay anonymous. This is a small open-source project: there is no guaranteed response time, no bug bounty,
and the software is provided "as is", without warranty, under the [MIT licence](LICENSE).
