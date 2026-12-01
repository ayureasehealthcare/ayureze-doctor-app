# AyurEze Doctor — project rules for Claude Code

The full requirements, priority matrix and implementation tracker live in the patient repository (ayureasehealthcare/Patientapp) under docs/: AYUREZE_MASTER_REQUIREMENTS.md, FEATURE_PRIORITY_MATRIX.md, IMPLEMENTATION_TRACKER.md.

- Read `docs/AYUREZE_MASTER_REQUIREMENTS.md` for the final requirements and `docs/IMPLEMENTATION_TRACKER.md` for current progress.
- Audit existing implementations before adding code. Preserve Patient v11 and Doctor New Design styling, current APIs, data and working features. Reuse SwastuAgent, action specifications, planner, confirmations, guide overlay, mood controller and Astra clinical workflows where present.
- Keep Swastu optional, voice/text accessible, Tamil/English capable and manually navigable. Preserve existing mascot identity and PNG fallback; no production 3D requirement without validated assets and performance.
- Authorise tools server-side, validate parameters and require exact explicit confirmation for consequential actions. Verify transaction outcomes; reconcile uncertain results and prevent duplicates.
- Swastu does not diagnose, prescribe or modify treatment independently. Astra outputs remain clinician-reviewed drafts. Only current doctor-approved instructions guide treatment. Clinical safety and security are release gates.
- Never expose secrets or private health data. Respect existing changes. No destructive migrations, production deployment, credential changes or real transactions without explicit approval.
- Work in small phases. Run relevant tests/builds and record evidence, changed files, blockers and honest status in the tracker. Do not report untested features as verified.
- Continue independent safe work when assets, credentials or clinical approvals are missing; feature-gate blocked functionality.
