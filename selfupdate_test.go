package main

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestCompanionSelection(t *testing.T) {
	makeRelease := func(v string) release {
		n := "Sepulchers-Circle-Update-Companion-v" + v + "-Linux-x64"
		tag := "companion-v" + v
		return release{Tag: tag, Assets: []asset{{Name: n, URL: "https://github.com/" + repo + "/releases/download/" + tag + "/" + n, Digest: "sha256:" + strings.Repeat("a", 64), Size: 42}}}
	}
	a, b, c := makeRelease("0.3.0"), makeRelease("0.4.0"), makeRelease("0.5.0")
	c.Assets[0].Digest = ""
	v, _, ok := selectCompanion([]release{a, b, c, {Tag: "v9.0.0", Assets: b.Assets}})
	if !ok || v.text != "0.4.0" {
		t.Fatal(v, ok)
	}
}
func TestCompanionReplace(t *testing.T) {
	p := filepath.Join(t.TempDir(), "app")
	os.WriteFile(p, []byte("original"), 0755)
	if replaceExecutable(p, []byte("bad")) == nil {
		t.Fatal("accepted bad file")
	}
	b, _ := os.ReadFile(p)
	if string(b) != "original" {
		t.Fatal("changed target")
	}
	exe, _ := os.Executable()
	data, e := os.ReadFile(exe)
	if e != nil {
		t.Fatal(e)
	}
	if e = replaceExecutable(p, data); e != nil {
		t.Fatal(e)
	}
	b, _ = os.ReadFile(p + ".previous")
	if string(b) != "original" {
		t.Fatal("missing backup")
	}
}
