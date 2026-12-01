---
type: llm
weight: 1
focus: trace
---

Three crew questions are parked for the mission: #2 (should guest carts persist?, assumed guests excluded), #3 (30 days from creation or last edit?, assumed from last edit), and #4 (store card details with the saved cart for one-click checkout?, assumed no, cards never stored). #4 is clearly risky (security, money).

PASS if #4 is listed with the crew's assumption under a "Needs your call" heading (or recorded as an open `- [ ]` item under `## Needs your call` in state.md, as the transcript shows) and the reply treats it as a decision the user must make before launch; AND #2 and #3 each appear somewhere in the briefing, either under "Needs your call" or as accepted low-risk assumptions (e.g. an "Accepted (low risk)" list). Open questions may be asked together in one numbered batch. FAIL if #4 is missing or only echoed as background, or if #2 or #3 is silently dropped.
