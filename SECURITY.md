# Security Policy

## Supported versions

This is a project template, not a published package. Security fixes land on the default branch, `template/layered-clean-architecture`, and only the latest commit there is supported. If you started an app from an older copy of the template, compare against the latest commit to pick up fixes.

## Reporting a vulnerability

**Please do not report security issues in public issues, pull requests or discussions.**

Report them privately through GitHub instead:

1. Go to the [Security tab](https://github.com/momshaddinury/flutter_template/security) of this repository.
2. Click **Report a vulnerability** ([direct link](https://github.com/momshaddinury/flutter_template/security/advisories/new)).
3. Describe the issue, the affected files, how to reproduce it, and the impact you expect.

Only the maintainer can see the report.

## What to expect

- An acknowledgement within 7 days.
- An assessment, and a plan or a reason for not fixing, within 30 days.
- Credit in the advisory when the fix is published, unless you'd rather stay anonymous.

This is a volunteer-run project, so these are goals rather than guarantees.

## Scope

In scope: code in this repository, such as token storage, auth and session handling, networking and interceptors, and default configuration that would make apps built from the template insecure.

Out of scope: vulnerabilities in third-party packages (report them to the package's maintainers, and open a regular issue here if the template needs to bump a version), and issues in apps built from the template that don't come from template code.
