# Functions

## Key ideas
- A function should do **one thing**. The practical test is not "how many statements" but **one level of abstraction per function**.
- Functions are **narratives**. The name states a concept; the body tells the story of that concept one step down in detail.

## Rules / heuristics from this chapter

### One level of abstraction per function
The name of a function declares a concept. The body decomposes it into steps at the *next* level of detail — plural steps are fine, three or four is normal. What matters is that every step sits at the **same altitude**.

Think of it as a staircase, using `renderPageWithSetupsAndTeardowns` as the example:

| Level | What lives there |
| --- | --- |
| 0 | `renderPageWithSetupsAndTeardowns` — the name / the concept |
| 1 | `isTestPage?`, `includeSetupAndTeardownPages`, `getHtml` — the body |
| 2 | find the parent page, walk the hierarchy, look up `"SetUp"` |
| 3 | `StringBuffer`, `.append()`, `pageData.getContent()`, string concat |

Listing 3-3's body is entirely level 1. Every statement is a *sibling*:

```java
public static String renderPageWithSetupsAndTeardowns(
    PageData pageData, boolean isSuite) throws Exception {
    if (isTestPage(pageData))
        includeSetupAndTeardownPages(pageData, isSuite);
    return pageData.getHtml();
}
```

The failure mode is **not** "too many concepts" — it's **mixed altitude**:

```java
// BAD — mixed levels
void renderPage() {
    if (isTestPage()) includeSetups();   // level 1
    StringBuffer b = new StringBuffer(); // level 3  <- the intruder
    b.append(pageData.getContent());     // level 3
}

// GOOD — flattened by extracting the low steps
void renderPage() {
    if (isTestPage()) includeSetups();
    return buildHtml();                  // level 1, hides the buffer work
}
```

The step count didn't drop. The low steps got pushed down a floor so the
remaining ones are level with each other. **Extraction goes downward: the
low-level details move into a new function, the high-level narrative stays put.**

### The TO-paragraph test
Describe the function as a brief *TO* paragraph. If each clause is a step in the story the name promises, the altitude is right:

> TO RenderPageWithSetupsAndTeardowns, we check to see whether the page is a test page and if so, we include the setups and teardowns. In either case we render the page in HTML.

If you find yourself writing "…we create a string buffer, append the parent path, then check if a SetUp page exists…", you've fallen through several floors. Those details belong *inside* `includeSetupAndTeardownPages`.

### The extraction test (G34)
A function is doing more than one thing if you can extract another function from it whose name is **not merely a restatement of its implementation**.

- `buildHtml` — a genuinely new concept. Good extraction, real new floor.
- `includeSetupAndTeardownsIfTestPage` — just the code read aloud. No new concept, no new floor, nothing gained.

If nothing is left to extract by that standard, the function is already doing one thing.

### Output arguments
![Output arguments](images/output-arguments.png)

Arguments are read as **inputs**. That expectation is so strong that an argument the function secretly *writes to* is a trap:

```java
appendFooter(s);
```

Does it append `s` as a footer to something? Or append some footer to `s`? You can't tell from the call site. You go look:

```java
public void appendFooter(StringBuffer report)
```

Now you know — but you paid for it. **Anything that forces you to check the signature is a double-take**, the same cognitive break as the `assertEquals(message, expected, actual)` triad. The declaration clarifies; it doesn't excuse.

The fix in an OO language is that you already *have* an output argument — it's `this`:

```java
report.appendFooter();
```

The thing being modified is now the receiver, where the reader expects mutation to land. Nothing to look up.

> If your function must change the state of something, have it change the state of its **owning object**.

Output arguments were a real necessity pre-OO. They mostly aren't now.

### Extract try/catch blocks — error handling is one thing
![Extract try/catch blocks](images/extract-try-catch-blocks.png)

`try`/`catch` blocks are ugly on their own. They confuse the structure of the code and **mix error processing with normal processing** — two altitudes, two reasons to change, one function. So extract the bodies of the `try` and the `catch` into functions of their own:

![Error handling is one thing](images/error-handling-is-one-thing.png)

```java
public void delete(Page page) {
    try {
        deletePageAndAllReferences(page);
    } catch (Exception e) {
        logError(e);
    }
}

private void deletePageAndAllReferences(Page page) throws Exception {
    deletePage(page);
    registry.deleteReference(page.name);
    configKeys.deleteKey(page.name.makeKey());
}

private void logError(Exception e) {
    logger.log(e.getMessage());
}
```

`delete` is now **all about error processing** — easy to understand and then ignore. `deletePageAndAllReferences` is **all about deleting a page** — error handling can be ignored. Each can be read and modified without the other in your head.

**Error handling is one thing.** A function that handles errors should do nothing else. That's what saves the refactor from violating the one-thing rule: `delete` isn't "deleting *and* logging", it's "run this operation, deal with failure" — a single concept whose body happens to be a `try`/`catch`.

**The structural test:** `try` should be the **first word in the function**, and there should be **nothing after** the `catch`/`finally` block. Anything sitting outside the try/catch means the function is doing error handling *plus* something else.

```java
// BAD — error handling is not the only thing here
void delete(Page page) {
    validate(page);            // <- before the try
    try { deletePageAndAllReferences(page); }
    catch (Exception e) { logError(e); }
    notifyListeners();         // <- after the catch
}
```

The extraction test agrees. Before extracting, `delete` yielded two real new concepts (`deletePageAndAllReferences`, `logError`) — so it was doing more than one thing. Afterwards nothing is left to extract but the `try`/`catch` scaffolding itself, and scaffolding isn't a concept.

## Notes / things I want to remember

**The Stepdown Rule.** The whole program should read top to bottom as a series of TO paragraphs, each descending a single level of abstraction:

> TO include the setups and teardowns, we include setups, then the test page content, then the teardowns.
> TO include the setups, we include the suite setup if this is a suite, then the regular setup.
> TO include the suite setup, we search the parent hierarchy for the `"SuiteSetUp"` page…

Each paragraph is written at one altitude and hands off to the next. The function names *are* the vocabulary of the narrative — which is why naming carries so much weight here. A badly named function is a sentence that doesn't parse. (Ch. 5 extends the same metaphor to file layout: a source file should read like a newspaper article — headline, broad strokes, then increasing detail. Details last, always.)

**Why it pays off:** a reader can stop at whatever depth answers their question. Someone asking "does this handle suites?" reads the top function and leaves. Someone debugging the actual page lookup keeps descending. Mixed altitude destroys that — it forces everyone to read everything.

**Quick heuristic:** statements at the right level answer **what** the function does. Statements a floor too low answer **how** one of those steps is implemented.

## Questions / disagreements
-
