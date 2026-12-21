package integration_tests

import (
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
)

func TestBuildJSON(t *testing.T) {
	f := newContractFixture(t)
	spec := `{"sections_dirs":["sections"],"modes":{"codex":{"plugin":"skills"},"claude":{},"opencode":{"plugins":false}}}`
	source := f.put(f.config, "build.json", spec)
	run := func(input, output, body string, want int, extra ...string) {
		t.Helper()
		args := []string{"build", "--spec", input, "--output", output}
		cmd := exec.Command(contractBinary, append(args, extra...)...)
		cmd.Dir = f.config
		if input != "-" {
			cmd.Dir = f.root
		}
		cmd.Env = []string{"PATH="}
		cmd.Stdin = strings.NewReader(body)
		out, err := cmd.CombinedOutput()
		if cmd.ProcessState == nil || cmd.ProcessState.ExitCode() != want {
			t.Fatalf("build %q: %v, want %d: %s", body, err, want, out)
		}
	}
	run(source, "one", "", 0)
	run("-", filepath.Join(f.root, "two"), spec, 0)
	run(source, "one", "", 2)
	for _, dir := range []string{"one", "two"} {
		for _, file := range []string{"latest", "config.json", ".agentbld.lock", ".targets"} {
			f.absent(filepath.Join(f.root, dir, file))
		}
	}
	f.run("render", 0, `--mode=codex:{"plugin":"skills"}`, "--mode=claude", `--mode=opencode:{"plugins":false}`)
	for _, file := range []string{"codex/AGENTS.md", "codex/plugin-skillset/Alpha/SKILL.md", "claude/CLAUDE.md", "opencode/AGENTS.md"} {
		want := f.read(filepath.Join(f.latest(), file))
		for _, dir := range []string{"one", "two"} {
			if got := f.read(filepath.Join(f.root, dir, file)); got != want {
				t.Fatalf("%s/%s differs from render", dir, file)
			}
		}
	}
	bad := filepath.Join(f.root, "bad")
	for _, body := range []string{`{}`, `{"sections_dirs":["sections"],"unexpected":1}`, spec + "{}", `{"sections_dirs":["sections"],"modes":{"foo":{}}}`, `{"sections_dirs":["sections"],"modes":{"claude":{"agents":1}}}`} {
		run("-", bad, body, 2)
	}
	run("-", bad, spec, 2, "--mode=claude")
	f.absent(bad)
}
