package internal

import (
	"encoding/json"
	"fmt"
	"io"
	"os"
	"path/filepath"

	"github.com/NonLogicalDev/tool.agentbld/internal/engine"
)

type buildFlags struct {
	Spec   string `required:"" help:"JSON build spec file, or - for stdin."`
	Output string `required:"" type:"path" help:"New directory for the harness trees."`
}

type buildSpec struct {
	SectionsDirs []string                   `json:"sections_dirs"`
	Modes        map[string]json.RawMessage `json:"modes"`
}

// File inputs resolve relative to the spec. Piped specs use the working directory.
func readBuildSpec(path string) (buildSpec, error) {
	var spec buildSpec
	var input io.Reader = os.Stdin
	if path != "-" {
		file, err := os.Open(path)
		if err != nil {
			return spec, err
		}
		defer file.Close()
		input = file
	}
	decoder := json.NewDecoder(input)
	decoder.DisallowUnknownFields()
	if err := decoder.Decode(&spec); err != nil {
		return spec, fmt.Errorf("invalid build spec: %w", err)
	}
	if err := decoder.Decode(new(any)); err != io.EOF {
		return spec, fmt.Errorf("unexpected data after build spec")
	}
	if len(spec.SectionsDirs) == 0 {
		return spec, fmt.Errorf("build spec requires sections_dirs")
	}
	for i, dir := range spec.SectionsDirs {
		if dir == "" {
			return spec, fmt.Errorf("empty sections_dirs entry")
		}
		if !filepath.IsAbs(dir) {
			dir = filepath.Join(filepath.Dir(path), dir)
		}
		abs, err := filepath.Abs(dir)
		if err != nil {
			return spec, err
		}
		spec.SectionsDirs[i] = abs
	}
	return spec, nil
}

func runBuild(a cli, registry engine.Registry) error {
	if len(a.Mode) > 0 || len(a.SectionsDirs) > 0 || a.RenderDir != "" || a.Harness != (harnessOptions{}) {
		return fmt.Errorf("build takes its inputs from --spec only")
	}
	spec, err := readBuildSpec(a.Build.Spec)
	if err != nil {
		return err
	}
	var flags []string
	for _, name := range engine.SortedKeys(spec.Modes) {
		if _, ok := registry[name]; !ok {
			return fmt.Errorf("unsupported harness %q", name)
		}
		flags = append(flags, name+":"+string(spec.Modes[name]))
	}
	modes, err := parseModes(flags, registry)
	if err != nil {
		return err
	}
	plans, _, err := buildPlans(registry, modes, spec.SectionsDirs, a.Build.Output)
	if err != nil {
		return err
	}
	return engine.WriteBuild(a.Build.Output, plans)
}

func buildPlans(registry engine.Registry, modes resolvedModes, sections []string, root string) (map[string]*engine.RenderPlan, engine.Snapshot, error) {
	plans := map[string]*engine.RenderPlan{}
	snap := engine.Snapshot{}
	for _, name := range engine.SortedKeys(modes) {
		handler, ok := registry[name]
		if !ok {
			return nil, nil, fmt.Errorf("unsupported harness %q", name)
		}
		next, value, err := handler.Build(registry, modes[name], sections, root)
		if err != nil {
			return nil, nil, err
		}
		plans[name] = next
		snap[name] = value
	}
	if len(plans) == 0 {
		return nil, nil, fmt.Errorf("no supported harness selected")
	}
	return plans, snap, nil
}
