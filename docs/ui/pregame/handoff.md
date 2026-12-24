# Pre-game entry

Reviewed the 6852a8a first-visit export at 360×640 (/tmp/paizin-captures-1521629208/login.png) and /tmp/pregame-ref/target-proof.png. The current campus and cream panel fit. Replace the credential form with an objective, two clear play choices and accessible help and settings above the fold. Check on an unseated fresh browser via the exported game before expanding to identity, rooms and setup. Preserve the campus and readable raised controls.

The live Chromium sample /tmp/paizin-captures-89565882/login.png passes at 360×640. Campus, objective and all four controls fit without scrolling. Proceed with entry flow expansion.

## Integrated check

The exported client passed TestExport and TestSoloEntry over local TLS and WSS. At 360×640 a new browser picked Play Solo, entered a nickname, chose High Roller, Pahlawan and Budi, reloaded the page, reopened the draft from Continue Game, confirmed it, skipped the introduction, disabled tips and rolled. The setup projection for a four-human room was checked at 360×640, 540×760, 844×390 and 1280×800. A separate manual Chromium check filled a host room with three bots and verified the Start Game action led to setup. Recovery, revocation, joining, leaving and host authorization have Go tests. Physical Android testing is outstanding.

Local evidence includes [menu](menu.png), [host controls](host.png), [restored draft](restored.png), [introduction](intro.png) and [board](board.png). Captures are ignored. Reproduce via the opt-in Go checks in the [browser workflow](../WORKFLOW.md) with the filter `-run '^(TestExport|TestSoloEntry)$'`.

## AI disclosure

Reviewed menu.png and /tmp/ai-disclosure/target.png at 360×640, first visit before seating. Start with Play Solo. Keep the branded panel and campus, show the full notice and both controls above the fold, and lead with the agreement action. Go Back must return to the menu without saving.

Reviewed the live solo sample /tmp/paizin-solo-1168543468/nickname.png against the target at 360×640. The heading, full text and both touch targets fit above the fold with the intended hierarchy. Expand the same gate to Friends, invitations and Continue Game.

The final export passed TestExport and TestSoloEntry. Chromium showed the [disclosure](disclosure.png) on Continue Game and Friends. Go Back left local storage empty. Solo showed the notice again, acceptance saved version 1, and reload restored the student draft without a second prompt.
