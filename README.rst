=======
ship-it
=======

Desired state for my personal projects' deployments, managed with GitOps
practices. This repository holds configuration only. Application code lives in
each project's own repository.

Principles
==========

- **Git is the source of truth.** What is deployed is what is on ``main``.
- **Changes arrive by pull request.** CI runs a plan on every PR and applies
  on merge.
- **Drift is detected.** A scheduled job compares the repository with the real
  infrastructure and reports differences.
- **No long-lived credentials.** GitHub Actions authenticates to AWS with OIDC.

Layout
======

``apps/``
   One directory per deployed application. Each is its own root module with its
   own state, so a plan only touches one application.

``deployer/``
   The identity and permissions of CI: the OIDC provider, the plan and apply
   roles, and what each app lets them change. Applied by hand, so CI cannot
   change its own permissions.

``.github/workflows/``
   Plan, apply and drift detection workflows.
