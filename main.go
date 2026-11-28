package main

import (
	"archive/zip"
	"bufio"
	"bytes"
	"crypto/sha256"
	_ "embed"
	"encoding/hex"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"net/http"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"regexp"
	"runtime"
	"sort"
	"strconv"
	"strings"
	"time"
)

const name = "Sepulchers Circle - Update Companion"
const repo = "Sepulchers-Circle/Sepulcher-Maps"
const api = "https://api.github.com/repos/" + repo + "/releases?per_page=100"
const maxArchive = 32 << 20
const maxExpanded = 128 << 20

//go:embed bootstrap.zip
var bootstrap []byte

const bootstrapVersion = "0.1.0-alpha.5"

var client = &http.Client{Timeout: 45 * time.Second, CheckRedirect: func(req *http.Request, via []*http.Request) error {
	if len(via) >= 10 || req.URL.Scheme != "https" {
		return errors.New("unsafe or excessive redirect")
	}
	switch req.URL.Hostname() {
	case "github.com", "api.github.com", "raw.githubusercontent.com", "release-assets.githubusercontent.com", "objects.githubusercontent.com", "github-releases.githubusercontent.com":
		return nil
	}
	return errors.New("redirect outside GitHub")
}}
var versionRE = regexp.MustCompile(`^(?:v)?(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(?:-([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?$`)
var pathRE = regexp.MustCompile(`^[A-Za-z0-9_. -]+$`)
var requestRE = regexp.MustCompile(`(?m)^SepulcherMapsUpdateRequest\s*=\s*"(check|install):([0-9]{1,12})"\s*$`)

type config struct {
	AddOns  string `json:"addons"`
	Channel string `json:"channel"`
}
type asset struct {
	Name   string `json:"name"`
	URL    string `json:"browser_download_url"`
	Digest string `json:"digest"`
	Size   int64  `json:"size"`
}
type release struct {
	Tag    string  `json:"tag_name"`
	Draft  bool    `json:"draft"`
	Pre    bool    `json:"prerelease"`
	Assets []asset `json:"assets"`
}
type version struct {
	core [3]int64
	pre  []string
	text string
}

func parseVersion(s string) (version, bool) {
	m := versionRE.FindStringSubmatch(strings.TrimSpace(s))
	var v version
	if m == nil {
		return v, false
	}
	v.text = strings.TrimPrefix(strings.TrimSpace(s), "v")
	for i := 0; i < 3; i++ {
		n, e := strconv.ParseInt(m[i+1], 10, 64)
		if e != nil {
			return v, false
		}
		v.core[i] = n
	}
	if m[4] != "" {
		v.pre = strings.Split(m[4], ".")
		for _, p := range v.pre {
			if numeric(p) && len(p) > 1 && p[0] == '0' {
				return v, false
			}
		}
	}
	return v, true
}
func numeric(s string) bool {
	if s == "" {
		return false
	}
	for _, c := range s {
		if c < '0' || c > '9' {
			return false
		}
	}
	return true
}
func cmp(a, b version) int {
	for i := 0; i < 3; i++ {
		if a.core[i] < b.core[i] {
			return -1
		}
		if a.core[i] > b.core[i] {
			return 1
		}
	}
	if len(a.pre) == 0 && len(b.pre) > 0 {
		return 1
	}
	if len(b.pre) == 0 && len(a.pre) > 0 {
		return -1
	}
	for i := 0; i < len(a.pre) && i < len(b.pre); i++ {
		x, y := a.pre[i], b.pre[i]
		if x == y {
			continue
		}
		nx, ny := numeric(x), numeric(y)
		if nx && ny {
			if len(x) < len(y) {
				return -1
			}
			if len(x) > len(y) {
				return 1
			}
		} else if nx != ny {
			if nx {
				return -1
			}
			return 1
		}
		return strings.Compare(x, y)
	}
	if len(a.pre) < len(b.pre) {
		return -1
	}
	if len(a.pre) > len(b.pre) {
		return 1
	}
	return 0
}
func selectRelease(rs []release, channel string) (version, asset, bool) {
	return selectAddonRelease(rs, channel, defaultAddon)
}
func selectAddonRelease(rs []release, channel string, addon addonSpec) (version, asset, bool) {
	var best version
	var selected asset
	found := false
	for _, r := range rs {
		v, ok := parseVersion(r.Tag)
		if !ok || r.Draft || (channel == "stable" && (r.Pre || len(v.pre) > 0)) {
			continue
		}
		for _, a := range r.Assets {
			if a.Name != addon.Folder+"-v"+v.text+".zip" && a.Name != addon.Folder+"-"+v.text+".zip" {
				continue
			}
			if !strings.HasPrefix(a.URL, "https://github.com/"+addon.Repository+"/releases/download/") || a.Size <= 0 || a.Size > maxArchive {
				continue
			}
			if !found || cmp(v, best) > 0 {
				best, selected, found = v, a, true
			}
		}
	}
	return best, selected, found
}
func get(url string, limit int64) ([]byte, error) {
	req, e := http.NewRequest("GET", url, nil)
	if e != nil {
		return nil, e
	}
	req.Header.Set("User-Agent", "Sepulchers-Circle-Update-Companion/"+companionVersion)
	if strings.HasPrefix(url, "https://api.github.com/") {
		req.Header.Set("Accept", "application/vnd.github+json")
	}
	res, e := client.Do(req)
	if e != nil {
		return nil, e
	}
	defer res.Body.Close()
	if res.StatusCode != 200 {
		return nil, &httpStatusError{code: res.StatusCode, host: req.URL.Hostname(), remaining: res.Header.Get("X-RateLimit-Remaining"), reset: res.Header.Get("X-RateLimit-Reset"), retry: res.Header.Get("Retry-After")}
	}
	if res.Request.URL.Scheme != "https" {
		return nil, errors.New("non-HTTPS response")
	}
	b, e := io.ReadAll(io.LimitReader(res.Body, limit+1))
	if e != nil {
		return nil, e
	}
	if int64(len(b)) > limit {
		return nil, errors.New("response exceeds size limit")
	}
	return b, nil
}
func tocVersion(dir string) (version, error) { return addonVersion(dir, defaultAddon) }
func addonVersion(dir string, addon addonSpec) (version, error) {
	b, e := os.ReadFile(filepath.Join(dir, addon.Folder+".toc"))
	if e != nil {
		return version{}, e
	}
	for _, s := range strings.Split(string(b), "\n") {
		if strings.HasPrefix(s, "## Version:") {
			if v, ok := parseVersion(strings.TrimPrefix(s, "## Version:")); ok {
				return v, nil
			}
		}
	}
	return version{}, errors.New("missing or invalid TOC version")
}
func atomicWrite(p string, b []byte) error {
	f, e := os.CreateTemp(filepath.Dir(p), ".sc-write-")
	if e != nil {
		return e
	}
	n := f.Name()
	defer os.Remove(n)
	if _, e = f.Write(b); e != nil {
		f.Close()
		return e
	}
	if e = f.Close(); e != nil {
		return e
	}
	return os.Rename(n, p)
}
func status(dir, state, installed, latest, detail string) error {
	if _, e := os.Stat(dir); e != nil {
		return e
	} // Keep the bridge data-only; quoted ASCII text is safe Lua.
	clean := func(s string) string {
		var b strings.Builder
		for _, r := range s {
			if r >= 32 && r <= 126 {
				b.WriteRune(r)
			}
		}
		return strconv.Quote(b.String())
	}
	s := fmt.Sprintf("-- Generated by Update Companion. Do not edit.\nlocal _, S = ...\nS.updateStatus = { state = %s, installed = %s, latest = %s, detail = %s, checked = %s }\n", clean(state), clean(installed), clean(latest), clean(detail), clean(time.Now().UTC().Format("2006-01-02 15:04 UTC")))
	return atomicWrite(filepath.Join(dir, "UpdateStatus.lua"), []byte(s))
}
func allowedPart(p string) bool {
	if p == "" || p == "." || p == ".." || !pathRE.MatchString(p) || strings.HasSuffix(p, ".") || strings.HasSuffix(p, " ") {
		return false
	}
	base := strings.ToUpper(strings.Split(p, ".")[0])
	if base == "CON" || base == "PRN" || base == "AUX" || base == "NUL" {
		return false
	}
	if len(base) == 4 && (strings.HasPrefix(base, "COM") || strings.HasPrefix(base, "LPT")) && base[3] >= '0' && base[3] <= '9' {
		return false
	}
	return true
}
func unpack(data []byte, dest string, want version) error {
	return unpackAddon(data, dest, want, defaultAddon)
}
func unpackAddon(data []byte, dest string, want version, addon addonSpec) error {
	z, e := zip.NewReader(bytes.NewReader(data), int64(len(data)))
	if e != nil {
		return e
	}
	if len(z.File) > 4000 {
		return errors.New("too many archive entries")
	}
	seen := map[string]bool{}
	var total uint64
	for _, f := range z.File {
		raw := strings.TrimSuffix(f.Name, "/")
		parts := strings.Split(raw, "/")
		if len(parts) < 1 || parts[0] != addon.Folder {
			return fmt.Errorf("unexpected archive root: %s", f.Name)
		}
		for _, p := range parts {
			if !allowedPart(p) {
				return fmt.Errorf("unsafe path: %s", f.Name)
			}
		}
		k := strings.ToLower(raw)
		if seen[k] {
			return fmt.Errorf("duplicate archive path: %s", f.Name)
		}
		seen[k] = true
		if f.Mode()&os.ModeSymlink != 0 || (!f.FileInfo().IsDir() && !f.Mode().IsRegular()) {
			return errors.New("unsupported archive entry type")
		}
		target := filepath.Join(append([]string{dest}, parts[1:]...)...)
		if f.FileInfo().IsDir() {
			if e = os.MkdirAll(target, 0755); e != nil {
				return e
			}
			continue
		}
		if len(parts) < 2 {
			return errors.New("invalid file root")
		}
		switch strings.ToLower(filepath.Ext(target)) {
		case ".lua", ".toc", ".xml", ".blp", ".tga", ".dds", ".ttf", ".otf", ".ogg", ".mp3", ".wav", ".txt", ".md":
		default:
			return fmt.Errorf("unsupported addon file: %s", f.Name)
		}
		if f.UncompressedSize64 > maxExpanded-total {
			return errors.New("expanded archive too large")
		}
		total += f.UncompressedSize64
		if e = os.MkdirAll(filepath.Dir(target), 0755); e != nil {
			return e
		}
		r, e := f.Open()
		if e != nil {
			return e
		}
		w, e := os.OpenFile(target, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0644)
		if e != nil {
			r.Close()
			return e
		}
		n, copyErr := io.Copy(w, io.LimitReader(r, int64(f.UncompressedSize64)+1))
		ce := w.Close()
		re := r.Close()
		if copyErr != nil {
			return copyErr
		}
		if ce != nil {
			return ce
		}
		if re != nil {
			return re
		}
		if uint64(n) != f.UncompressedSize64 {
			return errors.New("archive size mismatch")
		}
	}
	v, e := addonVersion(dest, addon)
	if e != nil || v.text != want.text {
		return errors.New("package TOC version does not match release tag")
	}
	return nil
}
func verify(data []byte, a asset) error {
	if int64(len(data)) != a.Size {
		return errors.New("download size mismatch")
	}
	if a.Digest != "" {
		sum := sha256.Sum256(data)
		if a.Digest != "sha256:"+hex.EncodeToString(sum[:]) {
			return errors.New("SHA-256 mismatch or unsupported digest")
		}
	}
	return nil
}
func install(addons string, data []byte, want version) error {
	return installAddon(addons, data, want, defaultAddon)
}
func installAddon(addons string, data []byte, want version, addon addonSpec) error {
	dir := filepath.Join(addons, addon.Folder)
	stage, e := os.MkdirTemp(addons, ".sc-stage-")
	if e != nil {
		return e
	}
	defer os.RemoveAll(stage)
	if e = unpackAddon(data, stage, want, addon); e != nil {
		return e
	}
	back := filepath.Join(filepath.Dir(filepath.Dir(addons)), "SepulchersCircleBackups")
	if e = os.MkdirAll(back, 0755); e != nil {
		return e
	}
	var old string
	if st, e := os.Lstat(dir); e == nil {
		if !st.IsDir() || st.Mode()&os.ModeSymlink != 0 {
			return errors.New("addon folder is not a regular directory")
		}
		old = filepath.Join(back, addon.Folder+"-"+time.Now().UTC().Format("20060102T150405.000000000"))
		if e = os.Rename(dir, old); e != nil {
			return e
		}
	} else if !os.IsNotExist(e) {
		return e
	}
	if e = os.Rename(stage, dir); e != nil {
		if old != "" {
			if restore := os.Rename(old, dir); restore != nil {
				return fmt.Errorf("install failed: %v; restore failed: %v; backup: %s", e, restore, old)
			}
		}
		return e
	}
	if old != "" {
		fmt.Println("Backup:", old)
	}
	return nil
}
func queued(addons string) string {
	root := filepath.Join(filepath.Dir(filepath.Dir(addons)), "WTF", "Account")
	accounts, _ := os.ReadDir(root)
	var reqs []string
	for _, a := range accounts {
		if !a.IsDir() {
			continue
		}
		b, e := os.ReadFile(filepath.Join(root, a.Name(), "SavedVariables", "SepulcherMaps.lua"))
		if e != nil || len(b) > 2<<20 {
			continue
		}
		m := requestRE.FindSubmatch(b)
		if m != nil {
			reqs = append(reqs, string(m[2])+":"+string(m[1]))
		}
	}
	sort.Strings(reqs)
	if len(reqs) > 0 {
		return reqs[len(reqs)-1]
	}
	return ""
}
func checkOne(c config, apply bool, reader *bufio.Reader, addon addonSpec) error {
	dir := filepath.Join(c.AddOns, addon.Folder)
	if st, err := os.Lstat(dir); err == nil && (!st.IsDir() || st.Mode()&os.ModeSymlink != 0) {
		return errors.New("addon folder is not a regular directory")
	} else if err != nil && !os.IsNotExist(err) {
		return err
	}
	installed, e := addonVersion(dir, addon)
	present := e == nil
	if e != nil && !os.IsNotExist(e) {
		return e
	}
	if !present {
		if _, err := os.Lstat(dir); err == nil {
			return errors.New("existing addon has no readable TOC; refusing to overwrite")
		}
	}
	iv := "not installed"
	if present {
		iv = installed.text
	}
	fmt.Println("Installed:", iv, " | Channel:", c.Channel)
	req := ""
	if addon.Folder == defaultAddon.Folder {
		req = queued(c.AddOns)
	}
	if req != "" {
		fmt.Println("In-game request:", strings.Split(req, ":")[1], "(saved at logout/reload)")
	}
	rs, networkErr := fetchReleases(addon.Repository, get)
	v, a, ok := selectAddonRelease(rs, c.Channel, addon)
	local := false
	bv, _ := parseVersion(bootstrapVersion)
	// A one-time embedded development build permits initial setup even before
	// the first remote release. Never downgrade or use it on the stable channel.
	if addon.Folder == defaultAddon.Folder && c.Channel == "development" && (!present || cmp(bv, installed) > 0) && (!ok || cmp(bv, v) > 0) {
		v = bv
		ok = true
		local = true
	}
	if !ok {
		if networkErr != nil {
			if present {
				_ = addonStatus(addon, dir, "error", iv, "", "Could not contact GitHub; try the companion again.")
			}
			return networkErr
		}
		if present {
			if e = addonStatus(addon, dir, "no-release", iv, "", "No matching packaged release has been published."); e != nil {
				return e
			}
		}
		fmt.Println("No matching GitHub release is available. Nothing changed.")
		return nil
	}
	if local {
		fmt.Println("Using the included initial addon build, not a GitHub release.")
		if networkErr != nil {
			fmt.Println("GitHub check failed:", networkErr)
		}
	}
	fmt.Println("Selected version:", v.text)
	if present && cmp(v, installed) <= 0 {
		_ = addonStatus(addon, dir, "current", iv, v.text, "No newer release available.")
		fmt.Println("Already up to date (no downgrade). ")
		return nil
	}
	if present {
		detail := "Run companion with WoW closed to install."
		if local {
			detail = "Included build available. Run companion with WoW closed."
		}
		if e = addonStatus(addon, dir, "available", iv, v.text, detail); e != nil {
			return e
		}
	}
	if !apply {
		fmt.Println("Update available. Run normally with WoW closed to install.")
		return nil
	}
	data := bootstrap
	if !local {
		data, e = get(a.URL, maxArchive)
		if e != nil {
			return e
		}
		if e = verify(data, a); e != nil {
			return e
		}
		if a.Digest == "" {
			fmt.Println("GitHub did not publish a digest; HTTPS, asset size and archive structure are checked.")
		}
	}
	if e = installAddon(c.AddOns, data, v, addon); e != nil {
		return e
	}
	detail := "Update installed. Ready to launch WoW."
	if local {
		detail = "Bundled build installed. No newer GitHub build verified."
	}
	if e = addonStatus(addon, dir, "installed", v.text, v.text, detail); e != nil {
		return e
	}
	fmt.Println("Installed", v.text)
	return nil
}
func validAddons(p string) (string, error) {
	p = strings.Trim(strings.TrimSpace(p), "\"")
	p, e := filepath.Abs(p)
	if e != nil {
		return "", e
	}
	if !strings.EqualFold(filepath.Base(p), "AddOns") || !strings.EqualFold(filepath.Base(filepath.Dir(p)), "Interface") {
		return "", errors.New("select the existing Interface/AddOns directory")
	}
	st, e := os.Stat(p)
	if e != nil || !st.IsDir() {
		return "", errors.New("AddOns directory not found")
	}
	return p, nil
}
func run(reader *bufio.Reader) error {
	path := flag.String("addons", "", "WoW Forever Interface/AddOns directory")
	channel := flag.String("channel", "", "stable or development (includes alpha/beta)")
	only := flag.Bool("check", false, "check only, never replace addon files")
	watch := flag.Bool("watch", false, "refresh status every 30 minutes (60 after failure); never install")
	launch := flag.String("launch", "", "optional game or launcher executable to start after check")
	flag.Bool("no-pause", false, "do not pause on exit")
	flag.Parse()
	cfgRoot, e := os.UserConfigDir()
	if e != nil {
		return e
	}
	cfgRoot = filepath.Join(cfgRoot, "SepulchersCircle")
	if e = os.MkdirAll(cfgRoot, 0700); e != nil {
		return e
	}
	cfgPath := filepath.Join(cfgRoot, "update-companion.json")
	c := config{Channel: "development"}
	if b, e := os.ReadFile(cfgPath); e == nil {
		_ = json.Unmarshal(b, &c)
	}
	if *path != "" {
		c.AddOns = *path
	}
	if c.AddOns == "" {
		fmt.Print("Paste your WoW Forever Interface/AddOns folder: ")
		s, _ := reader.ReadString('\n')
		c.AddOns = strings.TrimSpace(s)
	}
	c.AddOns, e = validAddons(c.AddOns)
	if e != nil {
		return e
	}
	if *channel != "" {
		c.Channel = *channel
	}
	if c.Channel != "stable" && c.Channel != "development" {
		return errors.New("channel must be stable or development")
	}
	b, _ := json.MarshalIndent(c, "", "  ")
	if e = atomicWrite(cfgPath, b); e != nil {
		return e
	}
	lock := filepath.Join(c.AddOns, ".sepulcher-companion.lock")
	f, e := os.OpenFile(lock, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0600)
	if e != nil {
		return fmt.Errorf("another companion may be running; if it crashed, remove %s: %w", lock, e)
	}
	f.Close()
	defer os.Remove(lock)
	if *watch {
		fmt.Println("Watching for releases every 30 minutes (60 after failure). Ctrl+C to exit. No addon packages will be installed.")
		stop := make(chan os.Signal, 1)
		signal.Notify(stop, os.Interrupt)
		defer signal.Stop(stop)
		tick := time.NewTicker(time.Minute)
		defer tick.Stop()
		var last time.Time
		var failed bool
		for {
			if watchDue(time.Now(), last, failed) {
				e = check(c, false, reader)
				failed = e != nil
				if failed {
					fmt.Println("Check failed:", e)
				}
				last = time.Now()
			}
			select {
			case <-stop:
				return nil
			case <-tick.C:
			}
		}
	}
	if e = check(c, !*only, reader); e != nil {
		return e
	}
	if *launch != "" {
		p, e := filepath.Abs(*launch)
		if e != nil {
			return e
		}
		cmd := exec.Command(p)
		cmd.Dir = filepath.Dir(p)
		if e = cmd.Start(); e != nil {
			return e
		}
		fmt.Println("Started", p)
		_ = cmd.Process.Release()
	}
	return nil
}

//go:embed gui.py
var linuxGUI string

func launchGUI() error {
	exe, err := os.Executable()
	if err != nil {
		return err
	}
	python, err := exec.LookPath("python3")
	if err != nil {
		return fmt.Errorf("Python 3 is required for the Linux GUI: %w", err)
	}
	cmd := exec.Command(python, "-c", linuxGUI, exe)
	cmd.Stdout, cmd.Stderr = os.Stdout, os.Stderr
	return cmd.Run()
}

func main() {
	if len(os.Args) == 2 && (os.Args[1] == "--companion-check" || os.Args[1] == "--companion-update") {
		if e := companionUpdate(os.Args[1] == "--companion-update"); e != nil {
			fmt.Println("Error:", e)
			os.Exit(1)
		}
		return
	}

	if runtime.GOOS == "linux" && (len(os.Args) == 1 || (len(os.Args) == 2 && os.Args[1] == "--gui")) {
		if err := launchGUI(); err != nil {
			fmt.Fprintln(os.Stderr, err)
			if k, e := exec.LookPath("kdialog"); e == nil {
				_ = exec.Command(k, "--title", name, "--error", "Unable to start the graphical companion. Ensure Python 3 and GTK 3 are installed.\n"+err.Error()).Run()
			}
			os.Exit(1)
		}
		return
	}
	fmt.Println(name, "v0.3.0")
	fmt.Println(strings.Repeat("-", 48))
	reader := bufio.NewReader(os.Stdin)
	e := run(reader)
	if e != nil {
		fmt.Println("Error:", e)
	}
	if runtime.GOOS == "windows" && len(os.Args) == 1 {
		fmt.Print("Press Enter to exit.")
		_, _ = reader.ReadString('\n')
	}
	if e != nil {
		os.Exit(1)
	}
}

// Scheduled checks never trigger merely because a SavedVariables file changes.
func watchDue(now, last time.Time, failed bool) bool {
	interval := 30*time.Minute
	if failed { interval = time.Hour }
	return last.IsZero() || now.Sub(last) >= interval
}
