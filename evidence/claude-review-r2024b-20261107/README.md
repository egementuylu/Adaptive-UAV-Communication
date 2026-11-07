# Actual verification of Claude review corrections

Source: 2ab48abda8e69dcd23414e654b996f66e498f0d8 (clean pre/post, runner enforced).
MATLAB R2024b Update9,24.2.0.3212159,PCWIN64, process exit0.
Full discovery:96 PASS,0 failed,0 incomplete. Separate comparison generation
also exit0; comparison.csv contains18 rows with exponent/d0/frequency/provenance.
This is new Codex execution evidence. Claude reviewer explicitly MATLAB NOT RUN.
No StudentB/human or corrected-head Claude PASS is inferred.

From clean checkout root:
E:\matlab\bin\matlab.exe -batch "addpath('scripts');run_week05_validation('C:/Users/Egemen/.codex/.chatgpt-projects/g-p-6ac158406f0c81919c329842bf5b50d3/claude-review-science-tests')" -logfile ../claude-review-science-launch.log
Comparison command: startupProject;addpath('experiments');t=runWeek05Comparison('config/week05_propagation_candidates.json');writetable(t,externalComparisonCsv)

Scope: synthetic channel comparison only.902/915/928MHz tests demonstrate explicit
configuration is consumed; they do not establish equipment/radio-mode/field or
regulatory validity. Week5 ACTIVE/PENDING,CP-L1-002 and F2/F7/F10/N2 OPEN.
Later documentation/evidence additions do not change tested source/config/tests.
Text evidence retained with LF and byte-preserving .gitattributes; old evidence
files remain unchanged. No raw BIN data or binary package is committed.
