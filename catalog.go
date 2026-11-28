package main

import (
	"bufio"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"strings"
)

// A catalog is data only: it can never select a custom executable or command.
// Every listed addon has its own repository and canonical folder/TOC/asset name.
type addonSpec struct {
	Folder     string `json:"folder"`
	Repository string `json:"repository"`
}
type catalog struct {
	Schema int         `json:"schema"`
	Addons []addonSpec `json:"addons"`
}

var defaultAddon = addonSpec{"SepulcherMaps", repo}

const catalogURL = "https://raw.githubusercontent.com/Sepulchers-Circle/Sepulcher-Maps/main/addon-catalog.json"

var folderRE = regexp.MustCompile(`^[A-Za-z][A-Za-z0-9_-]{0,63}$`)
var repoRE = regexp.MustCompile(`^Sepulchers-Circle/[A-Za-z0-9][A-Za-z0-9_.-]{0,99}$`)

func decodeCatalog(data []byte) ([]addonSpec, error) {
	var c catalog
	if err := json.Unmarshal(data, &c); err != nil {
		return nil, err
	}
	if c.Schema != 1 || len(c.Addons) > 64 {
		return nil, errors.New("unsupported catalog schema or size")
	}
	specs := []addonSpec{defaultAddon}
	seen := map[string]bool{strings.ToLower(defaultAddon.Folder): true}
	repos := map[string]bool{strings.ToLower(defaultAddon.Repository): true}
	for _, a := range c.Addons {
		if a == defaultAddon {
			continue
		}
		key, rkey := strings.ToLower(a.Folder), strings.ToLower(a.Repository)
		if !folderRE.MatchString(a.Folder) || !allowedPart(a.Folder) || !repoRE.MatchString(a.Repository) || strings.HasSuffix(a.Repository, ".") || seen[key] || repos[rkey] {
			return nil, fmt.Errorf("invalid or duplicate catalog addon: %s", a.Folder)
		}
		seen[key] = true
		repos[rkey] = true
		specs = append(specs, a)
	}
	return specs, nil
}
func fetchCatalog() ([]addonSpec, error) {
	data, err := get(catalogURL, 64<<10)
	if err != nil {
		return []addonSpec{defaultAddon}, err
	}
	specs, err := decodeCatalog(data)
	if err != nil {
		return []addonSpec{defaultAddon}, err
	}
	return specs, nil
}
func addonStatus(addon addonSpec, dir, state, installed, latest, detail string) error {
	if addon.Folder != defaultAddon.Folder {
		return nil
	} // Do not inject files into new addons without explicit bridge support.
	return status(dir, state, installed, latest, detail)
}
func check(c config, apply bool, reader *bufio.Reader) error {
	specs, err := fetchCatalog()
	if err != nil {
		fmt.Println("Catalog unavailable; using built-in Maps entry:", err)
	}
	if apply {
		fmt.Print("Close WoW completely. Install available updates for managed addons? [y/N] ")
		line, _ := reader.ReadString('\n')
		if strings.ToLower(strings.TrimSpace(line)) != "y" {
			fmt.Println("Installation skipped.")
			return nil
		}
	}
	var failures []error
	for _, addon := range specs {
		if addon.Folder != defaultAddon.Folder {
			if _, err := os.Lstat(filepath.Join(c.AddOns, addon.Folder)); os.IsNotExist(err) {
				fmt.Println("Not installed (skipped):", addon.Folder)
				continue
			}
		}
		fmt.Println("\n--- " + addon.Folder + " ---")
		if err := checkOne(c, apply, reader, addon); err != nil {
			fmt.Println("Failed:", err)
			failures = append(failures, fmt.Errorf("%s: %w", addon.Folder, err))
		}
	}
	return errors.Join(failures...)
}
