"""Tests for check_proof.py. Run: python3 -m unittest discover -s plugins/toolbox/skills/mr-ship/scripts"""
import http.server, os, subprocess, sys, tempfile, threading, unittest

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(HERE, "check_proof.py")
sys.path.insert(0, HERE)
import check_proof  # noqa: E402


def sh(repo, *args):
    return subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@t", "-C", repo, *args],
                          check=True, capture_output=True, text=True).stdout.strip()


class Media(http.server.SimpleHTTPRequestHandler):
    def do_HEAD(self):
        self.send_response(200 if self.path == "/ok.png" else 404)
        self.end_headers()

    def log_message(self, *a):
        pass


class CheckProof(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Media)
        threading.Thread(target=cls.srv.serve_forever, daemon=True).start()
        cls.url = f"http://127.0.0.1:{cls.srv.server_address[1]}"

    @classmethod
    def tearDownClass(cls):
        cls.srv.shutdown()

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.repo = self.tmp.name
        sh(self.repo, "init", "-q", "-b", "main")
        with open(os.path.join(self.repo, "a.txt"), "w") as f:
            f.write("a\n")
        sh(self.repo, "add", "a.txt")
        sh(self.repo, "commit", "-q", "-m", "add a")
        self.head = sh(self.repo, "rev-parse", "--short", "HEAD")

    def tearDown(self):
        self.tmp.cleanup()

    def run_check(self, body, title=""):
        path = os.path.join(self.repo, ".body.md")
        with open(path, "w") as f:
            f.write(body)
        return subprocess.run([sys.executable, SCRIPT, "--body", path, "--title", title, "--repo", self.repo],
                              capture_output=True, text=True)

    def good_body(self):
        return (f"## Why\nResolves PER-1\n\n## Proof\n"
                f"- ✅ Ran on `{self.head}`: `make test` → 12 passed\n"
                f"![shot]({self.url}/ok.png)\n\n## Screenshots\nN/A\n")

    def test_correct_body_passes(self):
        r = self.run_check(self.good_body(), title="feat: x")
        self.assertEqual(r.returncode, 0, r.stdout)
        self.assertIn("proof check: OK", r.stdout)

    def test_missing_proof_section_fails(self):
        r = self.run_check("## Why\nResolves PER-1\n\n## What\nStuff\n")
        self.assertEqual(r.returncode, 1)
        self.assertIn("no `## Proof` section", r.stdout)

    def test_ran_without_commit_fails(self):
        r = self.run_check("## Proof\n- ✅ Ran: `make test` → 12 passed\n")
        self.assertEqual(r.returncode, 1)
        self.assertIn("line 2: Ran line names no commit", r.stdout)

    def test_ran_on_commit_not_on_head_fails(self):
        sh(self.repo, "checkout", "-q", "-b", "side")
        sh(self.repo, "commit", "-q", "--allow-empty", "-m", "side")
        side = sh(self.repo, "rev-parse", "--short", "HEAD")
        sh(self.repo, "checkout", "-q", "main")
        r = self.run_check(f"## Proof\n- ✅ Ran on `{side}`: `make test` → ok\n")
        self.assertEqual(r.returncode, 1)
        self.assertIn("not on HEAD", r.stdout)

    def test_later_commit_touching_files_fails(self):
        with open(os.path.join(self.repo, "b.txt"), "w") as f:
            f.write("b\n")
        sh(self.repo, "add", "b.txt")
        sh(self.repo, "commit", "-q", "-m", "add b")
        later = sh(self.repo, "rev-parse", "--short", "HEAD")
        r = self.run_check(f"## Proof\n- ✅ Ran on `{self.head}`: `make test` → ok\n")
        self.assertEqual(r.returncode, 1)
        self.assertIn(f"later commit(s) {later} change b.txt", r.stdout)

    def test_later_empty_commit_is_covered(self):
        sh(self.repo, "commit", "-q", "--allow-empty", "-m", "empty")
        r = self.run_check(f"## Proof\n- ✅ Ran on `{self.head}`: `make test` → ok\n")
        self.assertEqual(r.returncode, 0, r.stdout)

    def test_after_merge_with_closing_word_fails(self):
        body = (f"Fixes PER-1\n\n## Proof\n- ✅ Ran on `{self.head}`: `make test` → ok\n"
                "- ⏭ After merge: run the nightly job, Friday\n")
        r = self.run_check(body)
        self.assertEqual(r.returncode, 1)
        self.assertIn("line 5: '- ⏭ After merge", r.stdout)
        self.assertIn("line 1 closes PER-1", r.stdout)

    def test_left_out_with_closing_word_in_title_fails(self):
        r = self.run_check("## Proof\n- ➖ Left out: the docs page, PER-2\n", title="PER-2 Closes PER-2 docs")
        self.assertEqual(r.returncode, 1)
        self.assertIn("title closes PER-2", r.stdout)

    def test_left_out_for_another_ticket_passes(self):
        body = (f"Resolves PER-1\nContributes to PER-2\n\n## Proof\n"
                f"- ✅ Ran on `{self.head}`: `make test` → ok\n- ➖ Left out: PER-2 docs, in PER-3\n")
        r = self.run_check(body)
        self.assertEqual(r.returncode, 0, r.stdout)

    def test_left_out_destination_key_does_not_scope_the_line(self):
        r = self.run_check("Resolves PER-1\n\n## Proof\n- ➖ Left out: docs, in PER-3\n")
        self.assertEqual(r.returncode, 1)
        self.assertIn("line 1 closes PER-1", r.stdout)

    def test_left_out_destination_falls_back_to_heading_key(self):
        r = self.run_check("Resolves PER-1\n\n## Proof\n### PER-2\n- ➖ Left out: docs, in PER-3\n")
        self.assertEqual(r.returncode, 0, r.stdout)

    def test_after_merge_with_issue_number_closed_fails(self):
        r = self.run_check("Closes #12\n\n## Proof\n- ⏭ After merge: run the nightly job, Friday\n")
        self.assertEqual(r.returncode, 1)
        self.assertIn("line 1 closes #12", r.stdout)

    def test_left_out_for_another_issue_number_passes(self):
        r = self.run_check("Closes #12\n\n## Proof\n- ➖ Left out: #13 docs, in #14\n")
        self.assertEqual(r.returncode, 0, r.stdout)

    def test_pr_number_does_not_scope_the_line_beside_a_letter_key(self):
        r = self.run_check("Resolves PER-1\n\n## Proof\n- ⏭ After merge: rerun on #124, Friday\n")
        self.assertEqual(r.returncode, 1)
        self.assertIn("line 1 closes PER-1", r.stdout)

    def test_pr_number_falls_back_to_heading_key(self):
        r = self.run_check("Resolves PER-1\n\n## Proof\n### PER-2\n- ⏭ After merge: rerun on #124, Friday\n")
        self.assertEqual(r.returncode, 0, r.stdout)

    def test_extension_inside_a_url_is_not_a_media_link(self):
        for url in ("https://www.movies.com", "https://host/logo.svg/edit", "https://host/a.png.html"):
            for line in (f"See {url}.", f"[site]({url})"):
                self.assertEqual(list(check_proof.links(line)), [], line)

    def test_media_url_keeps_its_query(self):
        url = "https://host/run.webm?t=1"
        for line in (f"Clip: {url}", f"[clip]({url})", f"See ({url})"):
            self.assertEqual(list(check_proof.links(line)), [url], line)

    def test_dead_bare_clip_url_fails_once(self):
        r = self.run_check(f"## Proof\nClip: {self.url}/gone.webm.\n")
        self.assertEqual(r.returncode, 1)
        self.assertIn(f"line 2: link does not answer (404): {self.url}/gone.webm\n", r.stdout)
        self.assertIn("1 failure(s)", r.stdout)

    def test_dead_markdown_clip_is_reported_once(self):
        r = self.run_check(f"## Proof\n[clip]({self.url}/gone.webm)\n")
        self.assertIn("1 failure(s)", r.stdout)

    def test_url_in_code_span_is_not_probed(self):
        r = self.run_check(f"## Proof\n- ✅ Ran on `{self.head}`: `curl {self.url}/gone.png` → 404\n")
        self.assertEqual(r.returncode, 0, r.stdout)

    def test_extensionless_github_attachment_is_a_link(self):
        url = "https://github.com/user-attachments/assets/0a1b-2c"
        for line in (f"Clip: {url}.", f"[clip]({url})", f"![shot]({url})"):
            self.assertEqual(list(check_proof.links(line)), [url])

    def test_dead_image_link_fails(self):
        body = f"## Proof\n- ✅ Ran on `{self.head}`: `make test` → ok\n![shot]({self.url}/gone.png)\n"
        r = self.run_check(body)
        self.assertEqual(r.returncode, 1)
        self.assertIn("line 3: link does not answer (404)", r.stdout)

    def test_unreachable_clip_link_fails(self):
        body = f"## Proof\n- ✅ Ran on `{self.head}`: ok\n[clip](http://127.0.0.1:9/run.webm)\n"
        r = self.run_check(body)
        self.assertEqual(r.returncode, 1)
        self.assertIn("link does not answer", r.stdout)


if __name__ == "__main__":
    unittest.main()
