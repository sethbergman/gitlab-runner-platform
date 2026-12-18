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

- **CII-Best-Practices (0):** this clears once the project holds an OpenSSF Best Practices badge, which is self-certified and can be started at any time.
- **Branch-Protection's up-to-date rule:** requiring branches to be current with `main` before merging works with one maintainer. Whether to turn it on is a separate choice, since it makes each queued pull request rebuild after every merge.

## Consequences

- A Code-Review, Maintained or approval-rule alert in the Security tab is expected, not new work. It can be dismissed as "won't fix" with a link to this record.
- Maintained should clear on its own from about 2027-02-14, 90 days after the repository was created. If it is still 0 after that, it is real work again.
- When a second maintainer joins, revisit this record: require one approving review and code-owner review, dismiss stale reviews on push, and require approval of the last push, then supersede this record.
