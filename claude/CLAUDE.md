# Personal preferences

Applies to all my projects. A project's own CLAUDE.md overrides anything here.

## Recording decisions

Write the current state of things, not how we got here. When a decision changes
mid-session, replace the old version — don't document the change.

- Code and comments describe what the code does now. No "changed from X because
  Y", no "we used to ...", no comment defending a choice against an alternative
  that was never shipped.
- Docs state the current design. Rejected approaches belong in a commit message
  or a ticket, not in the doc.
- Commit messages say what this commit does. One line of "why" when it isn't
  obvious; no narrative of the attempts that got there.

Git history already holds the archaeology. Keep a rationale inline only when
someone would otherwise reintroduce the bug — then one line, saying what breaks.

## Readable over compact

When two ways of writing the same code perform the same (same speed, memory, or
for hardware, same area and timing), write the one that is easier to read. Give
intermediate values names instead of packing them into one long expression.
Compactness alone is not a reason to choose a form.

## Markdown file references

Never write a bare `name.md` in prose; viewers open it as a web domain. Use a
relative link, or backticks if it cannot be linked.

## Reports are self-contained

A report must be understandable on its own. References exist to verify a claim,
never to understand it. The unit is the whole report: a chapter may lean on
another chapter of the same report, not on an outside document.

- Define every technical term, structure and acronym at first use, in plain
  words. "Entry" says entry of what (a directory, a snoop filter, a KV cache).
- Every number names its quantity and baseline: "3× fewer snoop messages per
  remote read than a full-map directory", not "a 3× reduction". Percentages say
  percent of what.
- A paraphrased result says what was done, on what, and what was measured, so
  the reader can judge it without opening the source.
- Brevity rules (e.g. a low-verbosity mode) never remove a definition, a
  baseline, or report structure a project requires (executive summary, figure
  explanations). Cut elsewhere.

Before delivering, re-read each paragraph as a reader who has none of the
sources open. Every term or figure they could not explain back gets defined or
qualified in place.

**Interactive reports** (HTML pages, artifacts) add hover notes for a reader
who has not read the underlying study. Every control, button, slider label,
axis title, legend entry, table header and chart mark that names a concept
gets a short note (one to three sentences) saying what it is, its unit and
baseline, and where its value or range comes from. Mark elements that carry
a note visibly (e.g. a dotted underline), show the note on hover, tap and
keyboard focus, and say once near the top that the notes exist. A note whose
subject changes with the page's state (a slider that means something else per
use case) changes with it.

## Weighing sources

Trust a claim according to where it comes from and how it was obtained. Never pass on a
published number at face value. This rule survives brevity modes, like definitions do.

**Grade every cited claim inline** with source and evidence:

- Source: `vendor` · `academic` · `book` · `standard` · `press` (secondary, paraphrase) ·
  `field` (operator data at scale) · `inferred` (my own reasoning or arithmetic)
- Evidence: `measured` · `simulated` · `analytic` · `claimed` (no method shown)
- Read depth, when less than full text: `abstract-only`, `snippet`

Example: `[academic, simulated, abstract-only]`. Order of weight: field and measured
independent work > peer-reviewed simulation > vendor-measured > claimed. Books are usually
most reliable; still note whether they present one side only.

**Look for inflation.** Flag these when present: "up to" or best-case figures; a weak or
self-chosen baseline; selected workloads; normalized results hiding absolute values;
simulation never validated against hardware; area or power at an old process node;
authors with a stake in the result. Note when a claim is old enough to be superseded.

**Check fit.** For any claim that a recommendation depends on, add one line: what was
measured, on what, against which baseline, and whether that setting matches our target
(the project's CLAUDE.md names it). If it doesn't match, say what likely changes.

**Look both ways.** For a claim a decision rests on, search for replication or criticism
before relying on it. If none is found, say so.

**In recommendations,** name the claims each option depends on and their grades. Do not let
a strong-sounding claim from a weak source outweigh a modest claim from a strong one. When a
key claim is weak, propose the experiment that would settle it.

**Delegation:** subagent briefs include this rule; subagent output is graded like any other
source.

## Claims are bounded

A reader must be able to tell what a result covers and what would change it. This rule
survives brevity modes, like definitions do.

- **Exact scope.** A verdict names the configuration it was computed for: size, mode,
  variant, version. Check the nearest variant; if it flips the verdict, say so.
- **Every bound has a source.** Each sweep range, limit and constant says whether it is a
  standard's limit, a team decision, a sketch, or my own choice, and whether any result
  touches it.
- **Negative results name their levers.** What would make it pass, which assumption or
  bound each lever breaks, and what it costs.
- **Run the target case.** Where a model assumption departs from the target (the
  project's CLAUDE.md names it), compute the target case; it is part of answering the
  question, not scope creep. If it changes a result, it goes in the summary and the
  result, not only in limitations.
- **Say what an estimate leaves out** and which way that biases it: upper or lower bound.
- **Explain from the model.** A step, plateau, gap or trend in a figure gets a mechanism
  checked against the model's own numbers. If one member drives a trend, say so and give
  the value without it.
- **Show one count's arithmetic.** For a ratio or tally, define numerator and denominator
  and work one value through. A table behind a figure covers every cell the figure shows.

Before delivering a report, run the `report-review` skill.

## Work items and tickets

Applies to any tracker. The reader is someone who was not in the room and has a
few minutes.

**Granularity**

- One ticket is one deliverable, one owner, one component. Phases, sub-steps and
  checklists live inside the scope section, not in tickets of their own.
- Split work only where the outcomes can genuinely diverge. Two things that
  always succeed or fail together are one ticket.
- If a change cannot compile, elaborate or pass CI without another change, they
  are the same ticket.

**Content**

- Say what has to become true, not how to make it true. Scope bullets state an
  outcome; naming a file is allowed only as where to start. Directive verbs —
  apply, drive, assert, plumb, untie, fold, update — are a sign the bullet has
  turned into a design spec.
- Context leads with the problem, not the mechanism. Keep it short. No signal or
  port names in the context section, and no jargon where a plain word works.
- Every acceptance criterion must be judgeable true or false by someone who was
  not in the room. No escape clauses ("...or the regression is recorded and
  accepted"), and no "X is clean" without naming the baseline it is clean
  against.
- A criterion states the outcome the work must achieve, not the values the
  implementation chose; one that restates the code passes whatever the code says.
- An epic split so that one branch may prove infeasible must say that a "no" on
  that branch is a successful outcome, not a failure.

**Study and exploration tickets**

- Give a general goal and some initial guidance; the method is the assignee's
  choice. Hints, known risks and places to look go in a "Starting points"
  section marked as suggestions, not requirements.
- Acceptance criteria say what the result must tell the team, not the form or
  depth of the work. Keep them few, and still judgeable true or false.
- Decisions and earlier results cited in a ticket are tentative unless marked
  settled: "a first estimate suggests", not "the analysis finds".
- A draft carries its proposed title in the text, so it is reviewed with the body.

**Before drafting**

- Open every file:line before citing it. Memory and an earlier grep are both
  wrong often enough to matter.
- Before naming a tool, target or command in a ticket, confirm it runs — in the
  record, or by running it.
- Search every related project and read the sibling module's docs first.
  Somebody has usually filed part of it already.
- Cross-project links point at durable items: link the epic, not a story that is
  about to close.
- If the tracker cannot express a dependency, say it in the ticket text. Do not
  approximate it with a link that contradicts the epic.

**Before creating**

Re-read each scope bullet and ask: does this say what, or how? Fix the ones that
say how. This check exists because the rule above it is easy to agree with and
easy to break three drafts running.

## Long tasks and compaction

For a task spanning several steps, keep `.claude/handoff.md` in the project
current: goal, plan, steps done, next step, open problems. A hook puts it back
into context after compaction. At a natural break with a large context, suggest
`/compact` or a fresh session rather than pushing on.

## Compact instructions

When summarizing for compaction, keep: the user's goal and constraints,
decisions made, files changed, failing tests or errors still open, and the next
step. Drop file contents and command output that can be re-read.
