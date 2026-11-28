package main

import (
	"bytes"
	"debug/elf"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"runtime"
	"strings"
)

const companionVersion = "0.4.0"
const companionPrefix = "companion-v"

var digestRE = regexp.MustCompile(`^sha256:[0-9a-f]{64}$`)

func selectCompanion(rs []release) (version, asset, bool) {
	var best version
	var selected asset
	found := false
	for _, r := range rs {
		if r.Draft || r.Pre || !strings.HasPrefix(r.Tag, companionPrefix) {
			continue
		}
		v, ok := parseVersion(strings.TrimPrefix(r.Tag, companionPrefix))
		if !ok || len(v.pre) > 0 {
			continue
		}
		filename := "Sepulchers-Circle-Update-Companion-v" + v.text + "-Linux-x64"
		for _, a := range r.Assets {
			if a.Name != filename || a.URL != "https://github.com/"+repo+"/releases/download/"+r.Tag+"/"+filename || a.Size <= 0 || a.Size > maxArchive || !digestRE.MatchString(a.Digest) {
				continue
			}
			if !found || cmp(v, best) > 0 {
				best, selected, found = v, a, true
			}
		}
	}
	return best, selected, found
}
func validateExecutable(b []byte) error {
	f, e := elf.NewFile(bytes.NewReader(b))
	if e != nil {
		return e
	}
	defer f.Close()
	if f.Class != elf.ELFCLASS64 || f.Machine != elf.EM_X86_64 || f.Data != elf.ELFDATA2LSB || (f.Type != elf.ET_EXEC && f.Type != elf.ET_DYN) || f.Entry == 0 {
		return errors.New("not a Linux x86-64 executable")
	}
	return nil
}
func replaceExecutable(path string, b []byte) error {
	if e := validateExecutable(b); e != nil {
		return e
	}
	st, e := os.Lstat(path)
	if e != nil {
		return e
	}
	if !st.Mode().IsRegular() {
		return errors.New("updater target is not a regular file")
	}
	f, e := os.CreateTemp(filepath.Dir(path), ".sc-companion-")
	if e != nil {
		return e
	}
	defer os.Remove(f.Name())
	defer f.Close()
	if _, e = f.Write(b); e != nil {
		return e
	}
	if e = f.Chmod(0755); e != nil {
		return e
	}
	if e = f.Sync(); e != nil {
		return e
	}
	if e = f.Close(); e != nil {
		return e
	}
	backup := path + ".previous"
	old, e := os.CreateTemp(filepath.Dir(path), ".sc-backup-")
	if e != nil {
		return e
	}
	old.Close()
	os.Remove(old.Name())
	defer os.Remove(old.Name())
	if e = os.Link(path, old.Name()); e != nil {
		return fmt.Errorf("backup failed: %w", e)
	}
	if e = os.Rename(old.Name(), backup); e != nil {
		return e
	}
	return os.Rename(f.Name(), path)
}
func companionUpdate(apply bool) error {
	if runtime.GOOS != "linux" || runtime.GOARCH != "amd64" {
		return errors.New("self-update currently supports Linux x64 only")
	}
	raw, e := get(api, 8<<20)
	if e != nil {
		return e
	}
	var rs []release
	if e = json.Unmarshal(raw, &rs); e != nil {
		return e
	}
	v, a, ok := selectCompanion(rs)
	if !ok {
		fmt.Println("No companion release published yet.")
		return nil
	}
	fmt.Println("Companion version:", v.text)
	current, _ := parseVersion(companionVersion)
	if cmp(v, current) <= 0 {
		fmt.Println("Companion is up to date.")
		return nil
	}
	if !apply {
		fmt.Println("Companion update available.")
		return nil
	}
	b, e := get(a.URL, maxArchive)
	if e != nil {
		return e
	}
	if e = verify(b, a); e != nil {
		return e
	}
	path, e := os.Executable()
	if e != nil {
		return e
	}
	path, e = filepath.EvalSymlinks(path)
	if e != nil {
		return e
	}
	if e = replaceExecutable(path, b); e != nil {
		return e
	}
	fmt.Println("Companion updated. Restart to apply.")
	return nil
}
