# PR39 independent review disposition — 2026-11-07

Owner supplied the attached Claude report, preserved in
PR39_WEEK4_S1_CLAUDE_20261107.md. It reports independent AI PASS for Week4
synthetic analytical software at 0d2274144d4b41a715c1c55818833a26f20339ba.
Claude explicitly did not run MATLAB. Its Python reproduction and hash checks
are reviewer-reported activities, not new executions by Codex.

| Finding | Disposition |
|---|---|
| W-1 stale status headers | Dated supersession notices added to research, plan and implementation. Historical checkpoints preserved. |
| W-2 named owner gate | Resolved: Egemen explicitly accepted the prepared explanation and closed Week4 in the project chat on 2026-11-07; verbatim confirmation in WEEK04_REVIEW.md. No Student B signature or independently authored explanation claimed. |
| W-3 Student B wording | S1 human review deferred to Week5; Week4 uses owner gate. |
| S1-a non-monotonic refinements | Both-pair empirical scale and limitation recorded below. No convergence-as-error-bound claim. Optional finer runs not required by PASS and not claimed executed. |
| S1-b grid quantum | Documented below. |
| S1-c plot coverage | Existing figure remains immutable, two pairs mixed, dB/angle only. All fraction metrics available in CSV; cosmetic redesign deferred. |
| S1-d derived CSV provenance | Actual PowerShell filtering command recorded below. |
| W-4 hardware-band applicability | Carry-forward retained; no selected hardware or changed numerical assumptions. |

## Numerical interpretation addendum (immutable original evidence retained)

The independent report counts 86/1024 non-monotone metric comparisons.
Fine-grid successive differences are empirical convergence indicators, not
guaranteed errors or monotonic convergence. Across BOTH tested pairs, observed
maximum absolute deltas are 0.06005337392dB, 0.0025 cap fraction, 0.0025
above3dB fraction and 0.08912124814deg. Rounded caution scales are <=0.061dB,
<=0.0025fraction and <=0.090deg for these cases only; not universal error bounds.
The finest-pair0.00125 fraction change is one0.005s interval in a4s phase;
the predeclared0.005 fraction tolerance is four such quanta.

The base24 finest CSV was generated after MATLAB by PowerShell, not by the
MATLAB runner. Exact operation from checkout root (original output preserved):

```powershell
Import-Csv ../s1-refined-run3/refined-metrics.csv |
  Where-Object {$_.caseGroup -eq 'base24' -and $_.dt_s -eq '0.005'} |
  Export-Csv evidence/s1-refined-r2024b-20261107/refined-base24-finest.csv -NoTypeInformation
```

No production code/config/test/script changed in this disposition; documentary
headers, review evidence and gate records only. Original MATLAB proof remains
at e8cb89a5ffe4729b25f98ddf705b1806546ce358. No new MATLAB rerun needed or claimed.
CP-L1-002 POLICY OPEN. No merge approval.
