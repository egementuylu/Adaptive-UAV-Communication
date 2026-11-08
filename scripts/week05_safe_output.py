"""Write-new-file-only output helper; protects raw inputs and existing outputs.

Purpose: every Week 5 tool that writes a file must never overwrite a raw input
(e.g. a canonical .BIN) or any existing file. The decision does not depend on
file extensions.
Rules:
  * if anything already exists at the output path (file, directory, symlink,
    dangling symlink, hard link) the write is refused;
    OUTPUT_IS_INPUT when it is the same file as a protected input (same path,
    relative/absolute spelling, symlink or hard link), otherwise OUTPUT_EXISTS;
  * the new file is opened with O_CREAT | O_EXCL (and O_NOFOLLOW where the
    platform has it), so a file or symlink created between the check and the
    open makes the open fail instead of following or truncating it;
  * if writing fails, only the file this call created is removed; inputs and
    pre-existing files are never touched.
Inputs: output path, payload bytes, iterable of protected input paths.
Outputs: the output path. Errors: ValueError('OUTPUT_IS_INPUT' | 'OUTPUT_EXISTS').
Validation: test_week05_safe_output.py (symlink/hard-link cases are SKIPPED with
a reason where the platform or file system does not support them).
"""
import os
from pathlib import Path


def check_new_output(out, protected=()):
    """Refuse an output path that already exists; report when it is a protected input."""
    out = Path(out)
    if os.path.lexists(out):
        for path in protected:
            try:
                if os.path.samefile(out, path):
                    raise ValueError('OUTPUT_IS_INPUT')
            except FileNotFoundError:
                continue  # dangling symlink at `out`, or missing protected path
        raise ValueError('OUTPUT_EXISTS')
    return out


def write_new(out, payload, protected=()):
    """Create `out` exclusively and write `payload`; never overwrite anything."""
    out = check_new_output(out, protected)
    flags = os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, 'O_BINARY', 0) | getattr(os, 'O_NOFOLLOW', 0)
    try:
        fd = os.open(out, flags, 0o644)
    except FileExistsError:
        raise ValueError('OUTPUT_EXISTS') from None
    created = os.fstat(fd)
    try:
        for path in protected:
            try:
                if os.path.samestat(created, os.stat(path)):
                    raise ValueError('OUTPUT_IS_INPUT')
            except FileNotFoundError:
                continue
        view = memoryview(payload)
        while view:
            written = os.write(fd, view)
            view = view[written:]
        os.fsync(fd)
    except BaseException:
        os.close(fd)
        try:
            if os.path.samestat(created, os.lstat(out)):
                os.unlink(out)
        except FileNotFoundError:
            pass
        raise
    os.close(fd)
    return out
