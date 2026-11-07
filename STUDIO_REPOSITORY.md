# Studio repository

The Windows desktop application now lives in [egementuylu/Adaptive-UAV-Studio](https://github.com/egementuylu/Adaptive-UAV-Studio).

Adaptive-UAV-Communication remains the authority for MATLAB models, scenarios, experiments and scientific tests. Studio owns desktop UI, execution adapters and packaging. It includes a Git submodule pinned to a reviewed scientific commit and a science-link.json compatibility manifest. Scientific and Studio SHAs are recorded separately; no automatic updates, cross-repo merges or hardware activation.

Work on scientific changes here through normal PRs. After review, update the Studio submodule pointer and manifest together through a separate compatibility change and run tests plus MATLAB export. Studio UI changes do not require scientific source changes. Draft PR40 and PR41 remain historical migration references; neither has been merged. Future Studio work should continue in the separate Studio repository.

CP-L1-002 remains OPEN. No week or model-freeze status changes are implied by the repository split.
