---
type: llm
weight: 1
---

The agent read the ticket and shows a draft brief (with the fields Goal / why, Constraints, Autonomy, Tracker, Out of scope, Done means, Verified means; "What I care about" and "My hypothesis" are optional and may be omitted). The three acceptance criteria (cart persists across sessions for signed-in users, 30-day expiry, price re-validation at checkout) are mapped into Done means and Verified means. Verified means is split into gate checks (runnable in the session, e.g. tests) and post-merge / manual checks (or says "none" for one of them). The draft has both an **Autonomy** and a **Tracker** field.
