#!/usr/bin/env python3
"""Check the Proof section of a PR/MR body against the branch, without a model.

Fails (exit 1), naming each offending line, when:
  - the body has no `## Proof` section;
  - a `Ran` line names no commit, names one that is not on HEAD, or files changed
    between that commit and HEAD (the run is older than the code);
  - an `After merge` or `Left out` line shares the body or title with a closing word
    (Fixes, Closes, Resolves) for the same ticket;
  - an image or clip link in the section does not answer (HTTP error or no response).

It does not judge what an image shows: that is the reviewer's job.

Usage: check_proof.py --body body.md [--title "PR title"] [--repo .] [--git git]
       (--body - reads stdin)
"""
import argparse, re, subprocess, sys, urllib.request

STATUS = re.compile(r"^\s*(?:[-*+]|\d+\.)?\s*(?:[^\w\s`]+\s*)?\**\s*(Ran|After merge|Left out)\b")
SHA = re.compile(r"\b[0-9a-f]{7,40}\b")
KEY = re.compile(r"\b[A-Z][A-Z0-9]+-\d+\b|(?<![\w&/])#\d+\b")  # ABC-123, or #12 on GitHub and GitLab
CLOSING = re.compile(r"\b(?:fix(?:e[sd])?|close[sd]?|resolve[sd]?)\b[:\s]+(?:\[)?([A-Z][A-Z0-9]+-\d+|#\d+\b)", re.I)
URL_CHAR = r"[^\s<>()\"'\]]"
# The extension must end the path: not the `.mov` of www.movies.com, nor logo.svg/edit or a.png.html.
MEDIA_EXT = r"\.(?:png|jpe?g|gif|webp|svg|mp4|webm|mov)(?:[?#]" + URL_CHAR + r"*|(?![\w/%-]|\.\w))"
LINKS = [
    re.compile(r"!\[[^\]]*\]\(\s*<?([^)\s>]+)"),
    re.compile(r"<(?:img|video|source)\b[^>]*\bsrc=[\"']([^\"']+)", re.I),
    re.compile(r"(?<!!)\[[^\]]*\]\(\s*<?([^)\s>]+" + MEDIA_EXT + r")", re.I),
    re.compile(r"https?://" + URL_CHAR + "+" + MEDIA_EXT, re.I),
    re.compile(r"https://github\.com/user-attachments/[\w./-]*\w"),  # no file extension
]
CODE_SPAN = re.compile(r"(`+).+?\1")


def proof_section(lines):
    """(start, end) line indexes of the `## Proof` section, or None."""
    start = next((i for i, l in enumerate(lines) if re.match(r"^##\s+Proof\s*$", l.strip(), re.I)), None)
    if start is None:
        return None
    end = next((j for j in range(start + 1, len(lines)) if re.match(r"^#{1,2}\s", lines[j])), len(lines))
    return start, end


def outside_fences(lines, start, end):
    fenced = False
    for i in range(start, end):
        if lines[i].lstrip().startswith(("```", "~~~")):
            fenced = not fenced
            continue
        if not fenced:
            yield i, lines[i]


def git(args, repo, gitbin):
    return subprocess.run([gitbin, "-C", repo, *args], capture_output=True, text=True)


def check_ran(n, line, repo, gitbin):
    shas = [s for s in SHA.findall(line) if git(["rev-parse", "--verify", "-q", s + "^{commit}"], repo, gitbin).returncode == 0]
    if not shas:
        return f"line {n}: Ran line names no commit of this repo: {line.strip()}"
    sha = shas[0]
    if git(["merge-base", "--is-ancestor", sha, "HEAD"], repo, gitbin).returncode != 0:
        return f"line {n}: Ran on {sha}, which is not on HEAD: {line.strip()}"
    changed = git(["diff", "--name-only", sha, "HEAD"], repo, gitbin).stdout.split()
    if changed:
        later = git(["log", "--format=%h", f"{sha}..HEAD", "--", *changed], repo, gitbin).stdout.split()
        return (f"line {n}: Ran on {sha}, but later commit(s) {', '.join(later)} change "
                f"{', '.join(changed[:5])}{' ...' if len(changed) > 5 else ''}: {line.strip()}")
    return None


def links(line):
    """Image and clip URLs of the line, each once; a URL inside a code span is not a link."""
    text = CODE_SPAN.sub("", line)
    return dict.fromkeys(url for rx in LINKS for url in rx.findall(text))


def line_keys(line):
    """Tickets a partial line is about. What follows its last comma is where or when, not what."""
    return KEY.findall(line.rpartition(",")[0] or line)


def answers(url):
    for method in ("HEAD", "GET"):
        req = urllib.request.Request(url, method=method, headers={"User-Agent": "check-proof", "Range": "bytes=0-0"})
        try:
            with urllib.request.urlopen(req, timeout=15) as r:
                return r.status < 400, str(r.status)
        except urllib.error.HTTPError as e:
            if method == "HEAD" and e.code in (403, 405, 501):
                continue
            return False, str(e.code)
        except Exception as e:  # DNS, refused, timeout
            return False, type(e).__name__
    return False, "no answer"


def check(body, title, repo, gitbin):
    lines = body.splitlines()
    sec = proof_section(lines)
    if sec is None:
        return ["body has no `## Proof` section"], []
    start, end = sec
    errors, notes, partial = [], [], []
    heading_keys = []
    for i, line in outside_fences(lines, start + 1, end):
        n = i + 1
        if re.match(r"\s*#+\s", line):
            heading_keys = KEY.findall(line)
        m = STATUS.match(line)
        if m and m.group(1) == "Ran":
            err = check_ran(n, line, repo, gitbin)
            if err:
                errors.append(err)
        elif m:
            partial.append((n, line.strip(), line_keys(line), heading_keys))
        for url in links(line):
            if not url.startswith(("http://", "https://")):
                notes.append(f"line {n}: relative link not checked: {url}")
                continue
            ok, why = answers(url)
            if not ok:
                errors.append(f"line {n}: link does not answer ({why}): {url}")
    closers = [("title", 0, title, k.upper()) for k in CLOSING.findall(title or "")]
    for i, line in outside_fences(lines, 0, len(lines)):
        closers += [("body", i + 1, line.strip(), k.upper()) for k in CLOSING.findall(line)]
    # When the closing words only name ABC-123 keys, a #12 is a PR number, not a ticket.
    numbered = any(key.startswith("#") for *_, key in closers)
    for n, text, own, inherited in partial:
        own, inherited = ([k for k in ks if numbered or not k.startswith("#")] for ks in (own, inherited))
        keys = own or inherited
        for where, cn, ctext, key in closers:
            if not keys or key in keys:
                at = "title" if where == "title" else f"line {cn}"
                errors.append(f"line {n}: '{text}' while {at} closes {key}: {ctext}")
    return errors, notes


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--body", required=True, help="body file, or - for stdin")
    ap.add_argument("--title", default="")
    ap.add_argument("--repo", default=".")
    ap.add_argument("--git", default="git", help="git binary")
    a = ap.parse_args()
    body = sys.stdin.read() if a.body == "-" else open(a.body, encoding="utf-8").read()
    errors, notes = check(body, a.title, a.repo, a.git)
    for note in notes:
        print(f"note: {note}")
    for err in errors:
        print(f"FAIL {err}")
    print("proof check: " + (f"{len(errors)} failure(s)" if errors else "OK"))
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
