package main

import (
	"os"
	"path/filepath"
	"testing"
)

func TestCatalog(t *testing.T) {
	a, e := decodeCatalog([]byte(`{"schema":1,"addons":[{"folder":"SepulcherMaps","repository":"Sepulchers-Circle/Sepulcher-Maps"},{"folder":"SepulcherBags","repository":"Sepulchers-Circle/Sepulcher-Bags"}]}`))
	if e != nil || len(a) != 2 {
		t.Fatal(a, e)
	}
	for _, s := range []string{`{"schema":2}`, `{"schema":1,"addons":[{"folder":"../WTF","repository":"Sepulchers-Circle/Bad"}]}`, `{"schema":1,"addons":[{"folder":"Bad","repository":"other/Bad"}]}`, `{"schema":1,"addons":[{"folder":"sepulchermaps","repository":"Sepulchers-Circle/Other"}]}`} {
		if _, e := decodeCatalog([]byte(s)); e == nil {
			t.Fatal("accepted", s)
		}
	}
}
func TestOtherAddon(t *testing.T) {
	a := addonSpec{"SepulcherBags", "Sepulchers-Circle/Sepulcher-Bags"}
	root := t.TempDir()
	addons := filepath.Join(root, "Interface", "AddOns")
	if e := os.MkdirAll(addons, 0755); e != nil {
		t.Fatal(e)
	}
	r := release{Tag: "v1.2.3", Assets: []asset{{Name: "SepulcherBags-v1.2.3.zip", URL: "https://github.com/Sepulchers-Circle/Sepulcher-Bags/releases/download/v1.2.3/SepulcherBags-v1.2.3.zip", Size: 1}}}
	v, _, ok := selectAddonRelease([]release{r}, "stable", a)
	if !ok || v.text != "1.2.3" {
		t.Fatal(v)
	}
	good := archive(t, map[string]string{"SepulcherBags/SepulcherBags.toc": "## Version: 1.2.3\n"})
	if e := installAddon(addons, good, v, a); e != nil {
		t.Fatal(e)
	}
	dir := filepath.Join(addons, a.Folder)
	if _, e := addonVersion(dir, a); e != nil {
		t.Fatal(e)
	}
	if e := addonStatus(a, dir, "current", "1.2.3", "1.2.3", ""); e != nil {
		t.Fatal(e)
	}
	if _, e := os.Stat(filepath.Join(dir, "UpdateStatus.lua")); !os.IsNotExist(e) {
		t.Fatal("unexpected bridge")
	}
	bad := archive(t, map[string]string{"SepulcherMaps/SepulcherMaps.toc": "## Version: 1.2.3\n"})
	if e := installAddon(addons, bad, v, a); e == nil {
		t.Fatal("accepted another addon's archive")
	}
}
