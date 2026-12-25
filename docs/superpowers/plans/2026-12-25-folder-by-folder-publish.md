# Publishing Existing Infrastructure by Top-Level Area Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Publish the current local infrastructure changes to GitHub as a sequence of clearly described commits, one top-level area at a time.

**Architecture:** Keep existing source content unchanged. Stage each approved top-level area separately, inspect its staged file list and whitespace, make one descriptive commit, and push that commit to the current `main` branch before starting the next area.

**Tech Stack:** Git, GitHub (`origin`), Terraform

**Spec:** Conversation-approved folder-by-folder publish design; no separate design file.

## Global Constraints

- Make one descriptive commit per top-level area, with nested folders grouped inside.
- Put the root `README.md` and `.gitignore` changes in a separate repository-docs commit.
- Push each commit to the current `main` branch after it is created.
- Keep Terraform state, `.terraform` working data, credentials, and sensitive `.tfvars` out of commits.
- Do not refactor or otherwise change the infrastructure code as part of publishing.
- Preserve intentional Markdown hard-break whitespace; do not normalize it as part of this publishing task.
- Skip a folder if it has no publishable files.

## Review Focus

- Remote `main` may advance or become protected during the sequence; stop on a rejected or non-fast-forward push and do not rewrite history.
- Ignored sensitive or generated files must not be forced into the index; inspect every staged file list before committing.
- An area may contain no files allowed by `.gitignore`; skip it rather than creating an empty commit.
- A commit may succeed while its push fails; report the exact commit and stop before processing the next area.
- A folder may have Terraform validation fixtures or generated files; preserve them only if they are tracked as source and are not excluded by the guardrails.

---

### Task 1: Preflighting the current worktree

**Files:**
- Inspect only; do not modify infrastructure files.

**Interfaces:**
- Consumes: Current worktree on `main`, with `origin/main` as its upstream.
- Produces: A verified list of publishable files grouped by the areas below.

- [ ] **Step 1: Check branch and worktree state**

Run: `git status --short --branch`
Expected: Current branch is `main`; identify all modified and untracked paths before staging.

- [ ] **Step 2: Check whitespace and review the root-file diff**

Run: `git diff --check` and `git diff --stat`
Expected: Root changes are limited to the intended `README.md` and `.gitignore` updates. Review any whitespace warnings; intentional Markdown hard-break spaces are preserved, and no other warnings are acceptable.

- [ ] **Step 3: Inventory untracked, non-ignored files**

Run: `git ls-files --others --exclude-standard`
Expected: Candidate paths belong to the agreed repository areas; confirm no state, credentials, secret material, or generated `.terraform` data is eligible for staging. Stop and report any unexpected or sensitive candidate rather than pushing it.

### Task 2: Publishing root repository documentation

**Files:**
- Modify: `.gitignore`
- Modify: `README.md`

**Interfaces:**
- Consumes: Preflight results from Task 1.
- Produces: One repository-docs commit on `main`, pushed to `origin`.

- [ ] **Step 1: Stage the two root files**

Run: `git add -- .gitignore README.md`
Expected: Only those two paths are staged.

- [ ] **Step 2: Verify staged content**

Run: `git diff --cached --name-only` and `git diff --cached --check`
Expected: The staged path list is exactly `.gitignore` and `README.md`; only the known intentional Markdown hard-break spaces in `README.md` may be reported.

- [ ] **Step 3: Commit the root documentation**

Run: `git commit -m "docs: document infrastructure setup and ignore generated state"`
Expected: A new commit containing only the two root files.

- [ ] **Step 4: Push the commit**

Run: `git push origin main`
Expected: The commit is accepted by `origin/main`. If rejected, stop and report; do not force-push.

### Task 3: Publishing the GitHub workflow

**Files:**
- Stage: `.github/`

**Interfaces:**
- Consumes: The successful root-docs push from Task 2.
- Produces: A CI workflow commit pushed to `origin/main`.

- [ ] **Step 1: Stage and verify `.github/`**

Run: `git add -- .github`; then inspect `git diff --cached --name-only` and run `git diff --cached --check`.
Expected: Only intended workflow files are staged, with no whitespace errors.

- [ ] **Step 2: Commit the workflow**

Run: `git commit -m "ci: add GitHub Actions workflow"`
Expected: A commit limited to `.github/`.

- [ ] **Step 3: Push the workflow commit**

Run: `git push origin main`
Expected: The commit is accepted. If rejected, stop and report.

### Task 4: Publishing backend bootstrap

**Files:**
- Stage: `bootstrap/`

**Interfaces:**
- Consumes: The successful `.github/` push from Task 3.
- Produces: A backend-bootstrap commit pushed to `origin/main`.

- [ ] **Step 1: Stage and verify `bootstrap/`**

Run: `git add -- bootstrap`; inspect `git diff --cached --name-only`; run `git diff --cached --check`.
Expected: Terraform source is staged; state files, provider binaries, and `.terraform` working data are not staged.

- [ ] **Step 2: Commit the bootstrap area**

Run: `git commit -m "infra: add Terraform backend bootstrap"`
Expected: A commit limited to publishable files under `bootstrap/`.

- [ ] **Step 3: Push the bootstrap commit**

Run: `git push origin main`
Expected: The commit is accepted. If rejected, stop and report.

### Task 5: Publishing reusable IaaS modules

**Files:**
- Stage: `modules/`

**Interfaces:**
- Consumes: The successful `bootstrap/` push from Task 4.
- Produces: An IaaS-module commit pushed to `origin/main`.

- [ ] **Step 1: Stage and verify `modules/`**

Run: `git add -- modules`; inspect `git diff --cached --name-only`; run `git diff --cached --check`.
Expected: Only intended module source and tests are staged; no generated or sensitive files.

- [ ] **Step 2: Commit the IaaS modules**

Run: `git commit -m "infra: add reusable IaaS modules"`
Expected: A commit limited to publishable files under `modules/`.

- [ ] **Step 3: Push the IaaS-module commit**

Run: `git push origin main`
Expected: The commit is accepted. If rejected, stop and report.

### Task 6: Publishing microservice modules

**Files:**
- Stage: `micro-modules/`

**Interfaces:**
- Consumes: The successful `modules/` push from Task 5.
- Produces: A microservice-module commit pushed to `origin/main`.

- [ ] **Step 1: Stage and verify `micro-modules/`**

Run: `git add -- micro-modules`; inspect `git diff --cached --name-only`; run `git diff --cached --check`.
Expected: Only intended module source and tests are staged.

- [ ] **Step 2: Commit the microservice modules**

Run: `git commit -m "infra: add microservice platform modules"`
Expected: A commit limited to publishable files under `micro-modules/`.

- [ ] **Step 3: Push the microservice-module commit**

Run: `git push origin main`
Expected: The commit is accepted. If rejected, stop and report.

### Task 7: Publishing PaaS modules

**Files:**
- Stage: `paas-modules/`

**Interfaces:**
- Consumes: The successful `micro-modules/` push from Task 6.
- Produces: A PaaS-module commit pushed to `origin/main`.

- [ ] **Step 1: Stage and verify `paas-modules/`**

Run: `git add -- paas-modules`; inspect `git diff --cached --name-only`; run `git diff --cached --check`.
Expected: Only intended module source and tests are staged.

- [ ] **Step 2: Commit the PaaS modules**

Run: `git commit -m "infra: add PaaS modules"`
Expected: A commit limited to publishable files under `paas-modules/`.

- [ ] **Step 3: Push the PaaS-module commit**

Run: `git push origin main`
Expected: The commit is accepted. If rejected, stop and report.

### Task 8: Publishing shared platform modules

**Files:**
- Stage: `platform-modules/`

**Interfaces:**
- Consumes: The successful `paas-modules/` push from Task 7.
- Produces: A shared-platform commit pushed to `origin/main`.

- [ ] **Step 1: Stage and verify `platform-modules/`**

Run: `git add -- platform-modules`; inspect `git diff --cached --name-only`; run `git diff --cached --check`.
Expected: Only intended module source and tests are staged.

- [ ] **Step 2: Commit the shared platform modules**

Run: `git commit -m "infra: add shared platform modules"`
Expected: A commit limited to publishable files under `platform-modules/`.

- [ ] **Step 3: Push the shared-platform commit**

Run: `git push origin main`
Expected: The commit is accepted. If rejected, stop and report.

### Task 9: Publishing IaaS environments

**Files:**
- Stage: `env/`

**Interfaces:**
- Consumes: The successful `platform-modules/` push from Task 8.
- Produces: An IaaS-environment commit pushed to `origin/main`.

- [ ] **Step 1: Stage and verify `env/`**

Run: `git add -- env`; inspect `git diff --cached --name-only`; run `git diff --cached --check`.
Expected: Publishable Terraform source and tests are staged; `.terraform`, state, and `.tfvars` secrets are excluded.

- [ ] **Step 2: Commit the IaaS environments**

Run: `git commit -m "infra: add IaaS environment configurations"`
Expected: A commit limited to publishable files under `env/`.

- [ ] **Step 3: Push the IaaS-environment commit**

Run: `git push origin main`
Expected: The commit is accepted. If rejected, stop and report.

### Task 10: Publishing microservice environments

**Files:**
- Stage: `micro-env/`

**Interfaces:**
- Consumes: The successful `env/` push from Task 9.
- Produces: A microservice-environment commit pushed to `origin/main`.

- [ ] **Step 1: Stage and verify `micro-env/`**

Run: `git add -- micro-env`; inspect `git diff --cached --name-only`; run `git diff --cached --check`.
Expected: Publishable Terraform source and tests are staged; `.terraform`, state, and `.tfvars` secrets are excluded.

- [ ] **Step 2: Commit the microservice environments**

Run: `git commit -m "infra: add microservice environment configurations"`
Expected: A commit limited to publishable files under `micro-env/`.

- [ ] **Step 3: Push the microservice-environment commit**

Run: `git push origin main`
Expected: The commit is accepted. If rejected, stop and report.

### Task 11: Publishing PaaS environments

**Files:**
- Stage: `paas-env/`

**Interfaces:**
- Consumes: The successful `micro-env/` push from Task 10.
- Produces: A PaaS-environment commit pushed to `origin/main`.

- [ ] **Step 1: Stage and verify `paas-env/`**

Run: `git add -- paas-env`; inspect `git diff --cached --name-only`; run `git diff --cached --check`.
Expected: Publishable Terraform source and tests are staged; `.terraform`, state, and `.tfvars` secrets are excluded.

- [ ] **Step 2: Commit the PaaS environments**

Run: `git commit -m "infra: add PaaS environment configurations"`
Expected: A commit limited to publishable files under `paas-env/`.

- [ ] **Step 3: Push the PaaS-environment commit**

Run: `git push origin main`
Expected: The commit is accepted. If rejected, stop and report.

### Task 12: Publishing infrastructure documentation

**Files:**
- Stage: `docs/`, including this plan.

**Interfaces:**
- Consumes: The successful `paas-env/` push from Task 11.
- Produces: A documentation commit pushed to `origin/main`.

- [ ] **Step 1: Stage and verify `docs/`**

Run: `git add -- docs`; inspect `git diff --cached --name-only`; run `git diff --cached --check`.
Expected: Only documentation files are staged; no generated or sensitive files.

- [ ] **Step 2: Commit the documentation**

Run: `git commit -m "docs: add infrastructure guides"`
Expected: A commit limited to publishable documentation under `docs/`.

- [ ] **Step 3: Push the documentation commit**

Run: `git push origin main`
Expected: The commit is accepted. If rejected, stop and report.

### Task 13: Publishing helper scripts

**Files:**
- Stage: `scripts/`

**Interfaces:**
- Consumes: The successful `docs/` push from Task 12.
- Produces: A helper-scripts commit pushed to `origin/main`.

- [ ] **Step 1: Stage and verify `scripts/`**

Run: `git add -- scripts`; inspect `git diff --cached --name-only`; run `git diff --cached --check`.
Expected: Only intended helper scripts are staged; credentials and sensitive `.tfvars` are excluded.

- [ ] **Step 2: Commit the helper scripts**

Run: `git commit -m "chore: add infrastructure helper scripts"`
Expected: A commit limited to publishable files under `scripts/`.

- [ ] **Step 3: Push the helper-scripts commit**

Run: `git push origin main`
Expected: The commit is accepted. If rejected, stop and report.

### Task 14: Verifying the published result

**Files:**
- Inspect only.

**Interfaces:**
- Consumes: All successful area pushes.
- Produces: Verified clean worktree and remote synchronization.

- [ ] **Step 1: Verify local and upstream state**

Run: `git status --short --branch` and `git log --oneline origin/main -12`
Expected: No publishable changes remain; `main` is synchronized with `origin/main`, and each area appears as its own descriptive commit.

- [ ] **Step 2: Verify no sensitive/generated paths were committed**

Run: `git log --name-only --format= origin/main -12`
Expected: No Terraform state, `.terraform` contents, credentials, or sensitive `.tfvars` paths appear in the pushed commits.
