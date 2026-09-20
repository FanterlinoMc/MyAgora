export const meta = {
  name: 'release-sweep',
  description: 'Review the unshipped MyAgora diff across seven dimensions in parallel, verify every finding against the code, and return the confirmed ones ranked by severity',
  phases: [
    { title: 'Review', detail: 'One agent per dimension, each reading only the diff and the files it names' },
    { title: 'Verify', detail: 'Each finding re-checked against the code by a second agent that tries to disprove it' },
  ],
};

// Heavy pre-release sweep for MyAgoraz. The everyday path is the /release-gate
// skill; this is for a big release, or when several passes have stacked up.
//
// It only reads and reports: no agent edits a file, runs git writes, builds,
// deploys or touches the database. Findings come back for the lead to act on.

const BASE = (typeof args !== 'undefined' && args && args.base) || 'origin/building';

const CONTEXT = `
MyAgoraz: a Flutter + Supabase marketplace for local Egyptian stores, bilingual
English/Arabic with full RTL, web (Firebase Hosting) and Android. Read CLAUDE.md
and docs/engineering/README.md before judging anything; they hold the rules that
are not visible in the code.

The release under review is everything in: git diff ${BASE}..HEAD

House rules that make a finding real here:
- Every app change must work on an UNMIGRATED database: a missing function,
  parameter, column or table (PGRST202/PGRST203/42883/PGRST204/PGRST205/42703)
  must fall back or hide the feature, never surface an error or an empty list
  that reads to a shopper as "nothing here".
- A failure shown as an empty state is a bug, not a style issue.
- A new string needs an 'en' entry, an 'ar' entry and a getter; a missing Arabic
  entry renders blank, never an error.
- The app is called Agora; MyAgoraz is the company and domain. Arabic glossary:
  position المرتبة, score النتيجة, reviews المراجعات, ratings التقييم,
  board الترتيب, Feed المنشورات.
- Nothing may claim review wording counts (its weight is 0), promise live
  tracking, or claim coverage MARKETING_BRIEF.md does not allow.
- Money lives in two places that must agree: the Dart client and the SQL
  functions (stock rule, delivery fee, order totals).

Report only defects you can point at with a file and line. No style preferences,
no speculation about code you did not read.
`;

const FINDINGS_SCHEMA = {
  type: 'object',
  properties: {
    findings: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          title: { type: 'string' },
          file: { type: 'string' },
          line: { type: 'number' },
          severity: { type: 'string', enum: ['high', 'medium', 'low'] },
          failure: { type: 'string', description: 'Concrete user-visible failure: input or state, then what goes wrong' },
          evidence: { type: 'string', description: 'What in the code proves it' },
        },
        required: ['title', 'file', 'severity', 'failure', 'evidence'],
      },
    },
  },
  required: ['findings'],
};

const VERDICT_SCHEMA = {
  type: 'object',
  properties: {
    isReal: { type: 'boolean' },
    reason: { type: 'string' },
    correction: { type: 'string', description: 'If the finding is partly right, what the accurate version is' },
  },
  required: ['isReal', 'reason'],
};

const DIMENSIONS = [
  {
    key: 'correctness',
    prompt: `Review the diff for correctness bugs: wrong conditions, off-by-one, null and
async mistakes, state that outlives its widget, providers invalidated at the wrong level,
races. Trace each one to what a user would see.`,
  },
  {
    key: 'unmigrated-db',
    prompt: `For every server call the diff adds or changes, check the unmigrated-database
rule above. Name the exact error code each call can get before its migration is applied,
and what the screen shows then. Flag any call that would surface an error or an empty list
instead of hiding the feature or falling back.`,
  },
  {
    key: 'money',
    prompt: `Review the money path only: cart, checkout, delivery fee, order totals and
status, café orders and second rounds. Check the Dart rules still match the SQL functions
they mirror (stock, fee, rounding), that no figure is invented when the server has not
priced it, and that an order cannot be written twice or charged twice.`,
  },
  {
    key: 'l10n-rtl',
    prompt: `Check every string the diff touches: 'en' entry, 'ar' entry and getter all
present; Arabic terms follow the glossary; Arabic goes through the Arabic text styles;
prices and rank numbers stay Western digits; no hand-flipped arrows; no new invisible or
bidi characters. Also flag any new copy that claims something the house rules forbid.`,
  },
  {
    key: 'layout',
    prompt: `Look for layout defects analyze cannot see: RenderFlex overflow, unbounded
constraints, a Row of text with no Flexible or Expanded, fixed widths that break at 320px
or at large text scale, and RTL mistakes. Nothing in this repo has been visually verified,
so weigh these heavily. Name the widget and the width or text scale where it breaks.`,
  },
  {
    key: 'security',
    prompt: `Review any migration, policy, RPC or storage rule in the diff: who can read
and write what, whether a client can set a derived or money column directly, SECURITY
DEFINER ownership and search_path, and overload traps (PGRST203). Also check no key or
secret entered the repo.`,
  },
  {
    key: 'performance',
    prompt: `Review for cost a user feels: work repeated on every rebuild, a request per
row, full-size images decoded into small boxes, a query capped at a page size that is then
filtered in Dart, listeners or controllers never released, and realtime subscriptions that
fan out widely.`,
  },
];

const results = await pipeline(
  DIMENSIONS,
  (d) =>
    agent(
      `${CONTEXT}\n\nYour dimension: ${d.prompt}\n\nStart by reading the diff (git diff ${BASE}..HEAD --stat, then the files that matter). Read only what you need. Return findings in the schema; an empty list is a fine answer.`,
      { label: `review:${d.key}`, phase: 'Review', schema: FINDINGS_SCHEMA },
    ),
  (review) =>
    parallel(
      (review.findings || []).map((f) => () =>
        agent(
          `${CONTEXT}\n\nAnother reviewer reported this finding. Try to DISPROVE it by reading the code.\n\nTitle: ${f.title}\nFile: ${f.file}${f.line ? ':' + f.line : ''}\nClaimed failure: ${f.failure}\nClaimed evidence: ${f.evidence}\n\nCheck whether the code really does this, whether something else already prevents it (a guard, a fallback, a caller that cannot pass that input), and whether the described failure would actually reach a user. Answer isReal false when it is already handled, when the path is unreachable, or when it is a preference rather than a defect.`,
          { label: `verify:${f.file}`, phase: 'Verify', schema: VERDICT_SCHEMA },
        ).then((v) => ({ ...f, verdict: v })),
      ),
    ),
);

const all = results.flat().filter(Boolean);
const confirmed = all.filter((f) => f.verdict && f.verdict.isReal);
const rank = { high: 0, medium: 1, low: 2 };
confirmed.sort((a, b) => rank[a.severity] - rank[b.severity]);

return {
  base: BASE,
  reviewed: all.length,
  confirmed: confirmed.length,
  dropped: all.length - confirmed.length,
  findings: confirmed.map((f) => ({
    severity: f.severity,
    title: f.title,
    where: f.line ? `${f.file}:${f.line}` : f.file,
    failure: f.failure,
    evidence: f.evidence,
    note: f.verdict.correction || '',
  })),
};
