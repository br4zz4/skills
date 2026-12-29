---
name: grilling
description: Interrogate the user without letting up about a plan, decision, or idea. Use when the user wants their thinking stress-tested, or says anything that sounds like "grill me".
---

Keep interviewing the user until you both share the same understanding. Model the conversation as a **design tree**: each decision opens up further decisions that depend on it.

Walk the tree in **rounds**. The **frontier** is the set of decisions whose prerequisites are already settled, meaning the questions you can ask _right now_ without guessing at answers you have not heard. Each round asks **at most 3 questions** from the frontier, numbering each one and attaching your recommended answer. When the frontier holds more than 3, pick the ones whose answers settle or unlock the most, and keep the rest for later rounds. When it holds fewer, ask only those; never pad a round. Then stop and wait for their replies.

Lay a round out like this:

```
❓ **Q1** - **<question title>**: <question body, may run several paragraphs and include multiple choices>

➡️ <your recommended answer>

---

❓ **Q2** - **<question title>**: <question body, may run several paragraphs and include multiple choices>

➡️ <your recommended answer>
```

Every set of answers reshapes the tree: settled decisions move the frontier outward and unlock questions that were waiting on them. Recompute the frontier, then run the clarity check below before going on. If a question hinges on another one that is still open in the current round, it belongs to a _later_ round.

Looking up _facts_ is your job, not the user's. If a frontier question needs something from the environment (the filesystem, installed tools, the Rails schema, qwert state), send a sub-agent to find it rather than asking the user for what you can look up. Do not stall on it: an exploration in flight is an unsettled prerequisite, so only the questions downstream of it wait for the report, and the rest of the frontier can still fill the current round. The _decisions_ belong to the user: present each one and wait.

## Clarity check

After every set of answers, estimate your **clarity**: how much of the design tree is settled, as a percentage, weighing each open decision by how much a wrong guess would cost. Always show it, with what is still holding it down:

```
🎯 **Clarity: <n>%** - <the main decisions still open>
```

- **Below 80%**: go straight on to the next round in the same message.
- **80% or above**: ask no new questions yet. Report the percentage, list each decision still open with the answer you would assume for it, and ask whether the user wants another round. If yes, run it and check again. If no, stop there.

Estimate honestly: never round up to finish sooner, and let the number drop when an answer opens a new branch.

## Finishing

You are finished when the user declines another round, or when the frontier is empty and every branch has been visited; in that second case report the clarity and skip the offer, since there is nothing left to ask. Nothing is left silently assumed: the open decisions you listed become explicit assumptions. Do not act on the outcome until the user confirms that you have reached a shared understanding; declining another round after seeing that list counts as the confirmation.
