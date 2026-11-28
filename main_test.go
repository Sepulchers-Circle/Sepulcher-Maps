package main

import (
	"archive/zip"
	"bytes"
	"crypto/sha256"
	"fmt"
	"os"
	"path/filepath"
	"testing"
)

func ver(s string) version {
	v, ok := parseVersion(s)
	if !ok {
		panic(s)
	}
	return v
}
func archive(t *testing.T, files map[string]string) []byte {
	t.Helper()
	var b bytes.Buffer
	z := zip.NewWriter(&b)
	for p, s := range files {
		f, e := z.Create(p)
		if e != nil {
			t.Fatal(e)
		}
		if _, e = f.Write([]byte(s)); e != nil {
			t.Fatal(e)
		}
	}
	if e := z.Close(); e != nil {
		t.Fatal(e)
	}
	return b.Bytes()
}
func TestVersion(t *testing.T) {
	ordered := []string{"0.1.0-alpha.1", "0.1.0-alpha.2", "0.1.0-alpha.10", "0.1.0-beta.1", "0.1.0", "0.2.0-alpha.1"}
	for i := 1; i < len(ordered); i++ {
		if cmp(ver(ordered[i-1]), ver(ordered[i])) >= 0 {
			t.Fatal(ordered[i])
		}
	}
	if _, ok := parseVersion("0.1.0-alpha.01"); ok {
		t.Fatal("invalid prerelease")
	}
}
func TestReleaseSelection(t *testing.T) {
	r := func(s string, pre bool) release {
		return release{Tag: "v" + s, Pre: pre, Assets: []asset{{Name: "SepulcherMaps-v" + s + ".zip", URL: "https://github.com/" + repo + "/releases/download/v" + s + "/test.zip", Size: 1}}}
	}
	rs := []release{r("0.1.0", false), r("0.2.0-alpha.10", true), r("0.2.0-alpha.2", true)}
	v, _, ok := selectRelease(rs, "development")
	if !ok || v.text != "0.2.0-alpha.10" {
		t.Fatal(v)
	}
	v, _, ok = selectRelease(rs, "stable")
	if !ok || v.text != "0.1.0" {
		t.Fatal(v)
	}
}
func TestArchive(t *testing.T) {
	good := map[string]string{"SepulcherMaps/SepulcherMaps.toc": "## Version: 0.1.0-alpha.2\nCore.lua\n", "SepulcherMaps/Core.lua": "-- test"}
	for _, p := range []string{"../escape.lua", "SepulcherMaps/../escape.lua", "SepulcherMaps/C:/bad.lua", "SepulcherMaps/CON.lua", "SepulcherMaps/evil.exe", "SepulcherMaps/CORE.lua", "SepulcherMaps/a\\b.lua"} {
		f := map[string]string{}
		for k, v := range good {
			f[k] = v
		}
		f[p] = "bad"
		if e := unpack(archive(t, f), t.TempDir(), ver("0.1.0-alpha.2")); e == nil {
			t.Fatalf("accepted %s", p)
		}
	}
	if e := unpack(archive(t, good), t.TempDir(), ver("0.1.0-alpha.2")); e != nil {
		t.Fatal(e)
	}
	if e := unpack(archive(t, good), t.TempDir(), ver("0.1.0")); e == nil {
		t.Fatal("accepted wrong version")
	}
}
func TestInstallAndStatus(t *testing.T) {
	root := t.TempDir()
	addons := filepath.Join(root, "Interface", "AddOns")
	dir := filepath.Join(addons, "SepulcherMaps")
	if e := os.MkdirAll(dir, 0755); e != nil {
		t.Fatal(e)
	}
	if e := os.WriteFile(filepath.Join(dir, "SepulcherMaps.toc"), []byte("## Version: 0.1.0-alpha.1\n"), 0644); e != nil {
		t.Fatal(e)
	}
	b := archive(t, map[string]string{"SepulcherMaps/SepulcherMaps.toc": "## Version: 0.1.0-alpha.2\n"})
	if e := install(addons, b, ver("0.1.0-alpha.2")); e != nil {
		t.Fatal(e)
	}
	v, e := tocVersion(dir)
	if e != nil || v.text != "0.1.0-alpha.2" {
		t.Fatal(v, e)
	}
	back, e := os.ReadDir(filepath.Join(root, "SepulchersCircleBackups"))
	if e != nil || len(back) != 1 {
		t.Fatal(back, e)
	}
	if e = status(dir, "available", v.text, "0.1.0-alpha.3", "hello"); e != nil {
		t.Fatal(e)
	}
	if e = status(dir, "current", v.text, v.text, "second write"); e != nil {
		t.Fatal(e)
	}
	if e = install(addons, []byte("bad"), ver("0.1.0-alpha.3")); e == nil {
		t.Fatal("accepted invalid archive")
	}
	v, e = tocVersion(dir)
	if e != nil || v.text != "0.1.0-alpha.2" {
		t.Fatal("installed folder changed")
	}
}
func TestDigest(t *testing.T) {
	b := []byte("test")
	a := asset{Size: int64(len(b)), Digest: fmt.Sprintf("sha256:%x", sha256.Sum256(b))}
	if e := verify(b, a); e != nil {
		t.Fatal(e)
	}
	a.Digest = "sha256:bad"
	if e := verify(b, a); e == nil {
		t.Fatal("accepted bad digest")
	}
}
func TestRequest(t *testing.T) {
	root := t.TempDir()
	addons := filepath.Join(root, "Interface", "AddOns")
	sv := filepath.Join(root, "WTF", "Account", "test", "SavedVariables")
	if e := os.MkdirAll(sv, 0755); e != nil {
		t.Fatal(e)
	}
	if e := os.WriteFile(filepath.Join(sv, "SepulcherMaps.lua"), []byte("SepulcherMapsUpdateRequest = \"install:1234567890\"\n"), 0644); e != nil {
		t.Fatal(e)
	}
	if q := queued(addons); q != "1234567890:install" {
		t.Fatal(q)
	}
}

func TestEmbeddedBootstrap(t *testing.T) {
	if e := unpack(bootstrap, t.TempDir(), ver(bootstrapVersion)); e != nil {
		t.Fatal(e)
	}
}
