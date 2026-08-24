# Chapter 3 Challenge — RateMyUjProfessor backend

Apply the Chapter 3 rules to a codebase I already wrote:
`~/Projects/ratemyuj/backend` (Spring Boot 3 + MongoDB, ~1100 lines of Java).

Everything below is a **target to fix myself**. No solutions in this file.

## Safety net

51 tests, all green before I start. Keep them green after every extraction.

```bash
cd ~/Projects/ratemyuj/backend
JAVA_HOME=/usr/lib/jvm/java-21-openjdk mvn -B test
```

> Gotcha: the system JDK is 26, the project targets 21, and Mockito's
> Byte Buddy can't instrument JDK 26 classes — 39 errors that have nothing to
> do with my code. Either pin `JAVA_HOME` as above or pass
> `-Dnet.bytebuddy.experimental=true`.

**Rules of engagement**
- Behavior must not change. Tests are the referee, not my memory.
- Don't edit anything under `src/test/`. If a test needs changing to pass, I broke something.
- Extract into private methods in the same class. Reach for a new class only when the extraction test genuinely produces a new *concept*.
- After every extraction, say the TO paragraph out loud. If it needs "and then", go again.

## Baseline

```bash
~/Projects/clean-code/part-1-principles/02-functions/method-lengths.sh \
  ~/Projects/ratemyuj/backend/src/main/java
```

Starting state:

| Lines | Method |
| --- | --- |
| 71 | `ReviewService.submit` |
| 48 | `ModerationService.moderate` |
| 22 | `OpenRouterClient.callModel` |
| 13 | `OpenRouterConfig.openRouterRestClient` |
| 11 | `HashService.hmac` |

Bob's guideline: functions should hardly ever be 20 lines, and 10 is the target.
**Win condition: nothing over 10 lines, tests still 51/51 green.**

---

## Level 0 — Audit before touching anything

For every public method in `service/`, `moderation/`, and `controller/`, write its
TO paragraph in one sentence. Don't refactor yet, just write them down.

The ones I can't finish without descending a floor mid-sentence are the real targets.
Check whether my list matches the table above — if it doesn't, the line count and my
judgment disagree, and that's worth knowing before I start cutting.

## Level 1 — `HashService.hmac` (`service/HashService.java:36`) — a trap

Structured-programming rule: `try` should be the first word in the function, and
nothing should come after the `catch`. This method has a guard clause *and* an
assignment before the `try`.

- Does it violate the rule as written? Yes.
- **Does Bob actually want me to change it?** Re-read what he says about the
  benefit of single-entry/single-exit only showing up in *large* functions.
- Decide, and write down *why* — including "leave it alone" as a legitimate answer.

The point of this one is calibration. The rules are not a linter.

## Level 2 — `OpenRouterClient.callModel` (`moderation/OpenRouterClient.java:44`)

22 lines doing four different jobs at three altitudes.

- Name the altitudes. Which statements are level 1, which fell through the floor?
- `0.0`, `500`, and `Map.of("type", "json_object")` are magic values with a comment
  explaining one of them. Chapter 4's rule: a comment explaining *what* a value means
  is usually a name waiting to be extracted.
- The emptiness check spans four `||` clauses and then `choices().get(0).message()`
  gets re-walked on the next line. Apply the extraction test to it — is there a real
  new concept there, or would the extracted name just restate the code?
- `complete` above it is already clean. Use it as the altitude reference.

## Level 3 — `ModerationService.moderate` (`moderation/ModerationService.java:97`)

The try/catch note in this chapter, applied directly.

- Two statements sit **before** the `try`, one of them a 9-line text block. What does
  the extract-try/catch rule say about that?
- The `catch` body is a 9-line object construction. The rule says extract the bodies
  of *both* the try and the catch. Do it and name them honestly — `handleError` is a
  restatement, not a concept. What is that block actually *for*?
- `long latency = System.currentTimeMillis() - start;` appears in both branches.
  After extraction, where does the timing belong? Does it belong in this method at all?
- The confidence-threshold block (`lines 116-122`) is policy, not flow. Which floor
  does it live on?
- **Final check:** when I'm done, is `moderate` *all about* error processing —
  easy to understand and then ignore? If I still have to read the happy path to
  understand the error path, I haven't separated them.

## Level 4 — `ReviewService.submit` (`service/ReviewService.java:51`) — the boss

71 lines. Before cutting, count the distinct things it does and write them as a
numbered list. (The class Javadoc already lists five steps — is that the same list?)

- **Altitude:** the method mixes repository lookups, business validation, nine
  consecutive setters, and DTO construction. Sort each line into a floor.
- **Try/catch:** `lines 88-93` have statements before *and* after. This is exactly
  the BAD example in my chapter notes. Fix it or justify not fixing it.
- **The switch (`lines 99-122`):** three branches, each doing set-status → save →
  build-response. Is that one thing repeated three times, or three separate things?
  Two defensible answers here — pick one and be able to defend it.
- **Output arguments / owning object:** the nine `review.setX(request.getY())` calls
  are this method reaching in and mutating another object's state. My own note says:
  *if your function must change the state of something, have it change the state of
  its owning object.* Where should that block live?
- **Note the asymmetry:** only the APPROVE branch touches `stats`. Does that survive
  the refactor, and do the tests prove it?

## Level 5 — Arguments (no code, just judgment)

- `publishedReviews(String professorId, String requesterHash, Pageable pageable)` is
  a triad. Is it the insidious kind (`assertEquals(message, expected, actual)`) or
  the worthwhile kind (`assertEquals(1.0, amount, .001)`)? Justify it.
- `ProfessorStatsService.applyDelta(professorId, rating, direction)` — `direction` is
  `+1` or `-1`. Is that a flag argument in disguise?
- `moderate(comment, professorName, courseCode)` — three arguments that always travel
  together. Chapter 3 has a name for what that means.

## Level 6 — Stretch

`frontend/src/App.jsx` is 670 lines in one file. Same rules, different language.
Only worth doing after the backend is at 10 lines a method.

---

## Scoring

| | |
| --- | --- |
| Tests still 51/51 green | required, not scored |
| No method over 20 lines | pass |
| No method over 10 lines | Bob's target |
| Every extracted name is a concept, not a restatement of its body | the real score |

The last row is the only one that can't be measured by a script, and it's the one
that matters. Re-run the extraction test on every name I invent: **would this name
be a new idea to someone who hasn't read the body?**
