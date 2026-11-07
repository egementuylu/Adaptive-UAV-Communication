# Lifecycle validation — follow-up

Two real Electron development-shell tests ran with the actual E:\matlab\bin\matlab.exe executable. Each used an isolated userData profile; the normal app and its jobs were left alone. The harness imports the production Electron main entry and therefore exercises its actual before-quit hook, server shutdown and Windows taskkill process-tree command.

- timeout: test-only in-memory allowlist timeout shortened to 1500 ms; final TIMED_OUT, child process gone, listener closed.
- quit: an allowlisted MATLAB test job starts; app.quit is called after 5 seconds; final CANCELLED, child process gone, listener closed.

This cancels MATLAB during startup/active process execution; it does not claim a full 85-test completion or termination during a particular solver step. No arbitrary MATLAB command is accepted by HTTP. Test profiles/caches are ignored by Git and excluded from future package staging.

The fixes persist timeout state before process termination and make repeated shutdown calls preserve a terminal result. Each job records its spawned child PID. Results and job records are alongside this report.

Reproduce from studio using Electron with electron/lifecycle-check.cjs, STUDIO_LIFECYCLE_MODE=timeout or quit and a new absolute STUDIO_LIFECYCLE_OUTPUT directory. Normal app entry has no environment-driven fault-injection hook.

Packaged diagnostic attempts exited 1 before creating job records. These attempts are NOT passes. The temporary packaged diagnostic hook was removed; the harness remains developer-only. Existing verified release-final EXE is unchanged. Dedicated packaged active-job quit/timeout verification remains open. The diagnostic release-lifecycle output is not a replacement delivery.

Independent Claude review and human UX review remain pending. Review handoff: PR #41 and studio/DESKTOP.md. No Claude reviewer was impersonated or review approval invented. No PR merge or CP-L1-002 closure.
