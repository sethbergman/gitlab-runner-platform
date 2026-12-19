# 0005: Accept the Scorecard findings that need a second maintainer or more time

- Status: accepted
- Date: 2026-12-17

## Context

[`scorecard.yml`](../../.github/workflows/scorecard.yml) runs OpenSSF Scorecard on every push to `main` and weekly, and files every check that scores below 10 in the Security tab. Some of those findings are work this repository can do. Others follow from the repository having one maintainer and being young, and no change here would clear them. Left unexplained, they read as open work and hide the findings that are.

As of the weekly run on 2026-12-14, the checks in the second group were:

- **Code-Review (0):** Scorecard counts changes approved by someone other than their author. GitHub does not let an author approve their own pull request, so with one maintainer no change can earn this.
- **Branch-Protection (3/10), the approval rules:** required approving reviews, code-owner review, dismissing stale reviews on push and approval of the last push all need a reviewer who is not the author.
- **Maintained (0):** Scorecard scores 0 for any repository created in the last 90 days. This one was created on 2026-11-16.

## Decision

Accept these three as below 10 while the repository has one maintainer, and rely on the controls that do not need a second person instead:

- `main` takes changes only through pull requests, and the ruleset has no bypass actors, the maintainer included.
- Nine CI jobs must pass, both GitOps legs included, and no new CodeQL alert of error severity or of medium security severity or higher may be introduced.
- Squash merges only, linear history, no force pushes and no deletion of `main`.
- [`CODEOWNERS`](../../.github/CODEOWNERS) names the maintainer, so turning on code-owner review later needs no other change.

This record covers only the findings above. It does not accept:

- **CII-Best-Practices:** Scorecard scores this by badge level (in progress 2, passing 5, silver 7, gold 10), so it stays below 10 until the badge reaches gold. The badge is self-certified; the entry is [project 18377](https://www.bestpractices.dev/projects/18377), opened 2026-12-19, and the README shows its current level.

## Branch-Protection's up-to-date rule

Decided 2026-12-19: `main` does not require a branch to be up to date before it merges.

Unlike the approval rules, this one works with one maintainer, so it was weighed on its merits:

- **What it would buy.** Every merge would have been tested against the exact `main` it lands on, which catches two pull requests that pass alone but break together. Scorecard would gain about one point at most: Branch-Protection scores in tiers, and without required reviews it stays capped near 3/10.
- **What it would cost.** Updates arrive in batches: `upstream.yml` opens several pull requests at once each week and Dependabot opens its grouped ones monthly. With the rule on, each merge sends every other open pull request back through all nine CI jobs (6 to 12 minutes each), so a batch of eight merges one CI run at a time. GitHub's merge queue, which removes that cost, is not offered for repositories owned by a user account.
- **What covers the gap.** CI runs every job again on each push to `main`, so a bad combination is caught on the commit that introduced it and fixed forward.

Revisit this if `main` goes red from a combination of pull requests that each passed alone, or if the repository moves to an organization where a merge queue is available.

## Consequences

- A Code-Review, Maintained or approval-rule alert in the Security tab is expected, not new work. It can be dismissed as "won't fix" with a link to this record.
- Maintained should clear on its own from about 2027-02-14, 90 days after the repository was created. If it is still 0 after that, it is real work again.
- When a second maintainer joins, revisit this record: require one approving review and code-owner review, dismiss stale reviews on push, and require approval of the last push, then supersede this record.
