# Windows desktop revision

This revision continues draft PR #40 in stacked draft PR #41. No merge is authorized or performed.

## Launch

Use the unsigned `Adaptive-UAV-Studio-0.1.0-Windows.exe` from the local `studio/release-final/` build output. It is a portable Windows x64 app: no browser, Node installation, login, internet service or installer is needed at runtime. It extracts its bundled runtime into the Windows temporary directory. The large development build is not code-signed; Windows may show an unsigned publisher warning. Do not treat it as a signed production release.

MATLAB R2024b is detected at `E:\matlab\bin\matlab.exe`. Set `STUDIO_MATLAB` before launching to override. Without MATLAB, historical trajectories, results and JPEG frames remain available; new jobs return a clear unavailable error. Run outputs are stored in `%APPDATA%\adaptive-uav-digital-twin-studio\runs`, not beside the EXE.

Development: `cd studio`, `npm ci`, `npm run build`, `npm run desktop`. Packaging: `npm run desktop:pack`. The production UI is served only inside the Electron window by the app-owned loopback server on an automatically selected port.

## What changed

- Electron application lifecycle owns Express and the active MATLAB child. Quitting closes the listener, marks an active job CANCELLED and terminates its Windows process tree. Job timeouts remain bounded.
- Sandboxed renderer; context isolation enabled, Node integration disabled, no preload/IPC bridge. Permission requests, external network requests, new windows and downloads are denied. Navigation is limited to the app origin. Express retains host/origin checks, bounded request schema, random mutation token and fixed MATLAB allowlist. CSP limits scripts and connections to self.
- Compact neutral/olive engineering surfaces, square controls, tabular metrics, clearer labels. Flight, experiment/test/source browsing and Run history are distinct modes. No hardware or physical-control APIs added.
- Synthetic moving rectangle / JPEG round-trip adapter: deterministic seed 42, 320×180 pixels, 45 frames, 15 frames/s, quality 70. Derived from the legacy rectangle generator and JPEG experiment but does not execute their scripts, change source folders, open players, require external videos, or call insertText/SSIM toolboxes. MSE and PSNR are computed from actual encoded/read-back bytes. JPEG payload estimate excludes transport and container overhead. Frames have independent playback/scrub controls in Run history; no false synchronization with RF trajectory.
- Recorded SHA stays attached to each historical export. New job records include source tree state plus hashes of MATLAB adapters, scientific code, config, tests and experiments. Packaged execution uses its embedded BUILD_SHA rather than requiring Git or claiming main is the tested desktop revision.

## Evidence

- R2024b Update 9 full suite: **85 passed, 0 failed, 0 incomplete**, exit 0, run `67b6af85-b979-4bf6-b1cb-d8d95eacae8f`. Recorded base SHA is a9fc068; adapter/input hashes identify exact working bytes. Scientific src/config/tests/experiments are unchanged from #40.
- Synthetic JPEG job: exit 0, run `1cd89e4b-dff5-4d36-9db5-ac71c22be481`, SHA fdc8277. 45 frame metrics; mean PSNR 33.216299596584236 dB, JPEG payload estimate 503.664 kbit/s. No simulated RF loss, SSIM or camera claims.
- Four flight exports: exit 0, run `7c355477-7ac1-43b9-9adf-168993132544`, SHA 7dae09b. Preserved original CSV/JSON/log bytes under validation/runs.
- Node/API **7/7**, no skips when integration opt-in is enabled; lint and production build pass locally. Bundle-size advisory remains. Runtime dependency audit: zero reported vulnerabilities; initial complete development dependency audit reported six moderate issues. No assertion that all development dependencies are vulnerability-free.
- Windows CI workflow added. Remote CI status must be checked separately; adding a workflow is not proof it passed. Normal CI unit tests skip the live API test unless its server is explicitly started.
- Computer Use desktop screenshot capture failed with `FrameArrived timed out`. Desktop smoke screenshots instead come from the actual Electron window's capturePage API, not mockups. Automated app navigation is separate from a completed human/manual UX review.

## Remaining work

| Priority | Gap | Status |
|---|---|---|
| P1 | Independent Claude review and human UX/security review | Pending; handoff checklist below |
| P1 | Physical motion dynamics / 6DOF / Gazebo or Simulink adapter | Not implemented; viewport is trajectory replay |
| P1 | RF-coupled frame delivery and live camera | Not implemented; JPEG test is independent |
| P1 | CP-L1-002, physical hard stops/cable twist/controller policy | OPEN; no hardware actuation |
| P2 | SSIM, adaptive encoding, Kalman/fusion/LQE | Extension slots; no invented metrics |
| P2 | Arbitrary legacy/Simulink execution | Browse-only until individually isolated and reviewed |
| P2 | Signed installer, smaller runtime package, custom app icon | Portable unsigned development release only |
| P2 | PDF/binary download and external links in desktop | Blocked by desktop policy; text/CSV/JSON and images render inside app |

## Claude / human review handoff

Review https://github.com/egementuylu/Adaptive-UAV-Communication/pull/41 against PR #40. Check packaged offline launch, missing-MATLAB replay, job timeout and quit-with-job cancellation, path/origin boundaries, schema and deterministic video metrics, archived byte hashes, legibility at Windows DPI scales, frame playback and source attribution. Verify CP-L1-002 remains OPEN. Do not merge either draft automatically. This handoff is prepared; no independent Claude review has been performed or claimed.

Security implementation reference: https://www.electronjs.org/docs/latest/tutorial/security

## Packaged execution verification

The actual portable EXE (build source 66dc757) launched successfully and reported `packaged: true`, an ephemeral 127.0.0.1 origin and renderer `typeof require === "undefined"`. Real capturePage screenshots include flight, Run history and Test explorer. The synthetic player advanced its scrub index to 4 (fifth frame) before pause. A real MATLAB export was then submitted through this EXE's own local API: run `027148ba-59f3-4cc8-b952-949429f08a7d`, `sourceTreeState: PACKAGED_BUILD`, exit 0. Its bundled science sources were read from the extracted portable workspace and results written to userData. Empty placeholder folders omitted by packaging cause startupProject warnings (5/9 nonempty path folders), not export errors. The initially failed missing-empty-directory startup log is preserved separately.

An additional missing-MATLAB check preserved all four replay series and returned HTTP 503 for new jobs. Quit-with-active-MATLAB and forced-timeout behavior is implemented but still needs dedicated packaged fault-injection/manual verification; it is not counted as a completed test.

Final delivery build: `165a697b6876c300fef1b524c34bf64819d9af33`. The final portable EXE was launched again after the history-layout cleanup. Packaged screenshots and playback probe were regenerated, and all **7/7 Node/API checks passed against this actual EXE's own ephemeral local server**. See packaged-smoke/verification.json and windows-artifact.json for source identity, checksum and probe results. No remote CI success or human/manual review is implied.

Lifecycle follow-up: see validation/lifecycle/README.md. Development-shell tests with real MATLAB passed for cancellation and timeout; packaged diagnostic attempts did not pass and remain open. The release-final delivery EXE is unchanged.

