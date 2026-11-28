package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"strconv"
	"strings"
	"time"
)

type httpStatusError struct {
	code int
	host, remaining, reset, retry string
}
func (e *httpStatusError) Error() string {
	msg := fmt.Sprintf("%s: HTTP %d", e.host, e.code)
	if (e.code == 403 || e.code == 429) && (e.remaining == "0" || e.retry != "") {
		msg += " (GitHub rate limit)"
		if n, err := strconv.ParseInt(e.reset, 10, 64); err == nil && n > 0 {
			msg += "; resets " + time.Unix(n, 0).UTC().Format("15:04 UTC")
		}
		if n, err := strconv.Atoi(e.retry); err == nil && n > 0 {
			msg += fmt.Sprintf("; retry after %d seconds", n)
		}
	}
	return msg
}

type releaseIndex struct {
	Schema int `json:"schema"`
	Repository string `json:"repository"`
	Releases []release `json:"releases"`
}

// Public static metadata published only after CI verifies immutable assets.
// Strict digest and URL checks apply to every indexed asset. Never accept
// malformed metadata or silently substitute unverified assets.
func decodeReleaseIndex(data []byte, repository string) ([]release,error) {
	var idx releaseIndex
	if err := json.Unmarshal(data, &idx); err != nil { return nil, err }
	if idx.Schema != 1 || idx.Repository != repository || idx.Releases == nil || len(idx.Releases) > 1000 {
		return nil, errors.New("invalid release index schema or repository")
	}
	seen := map[string]bool{}
	for _, r := range idx.Releases {
		v, ok := parseVersion(strings.TrimPrefix(r.Tag, "companion-"))
		if !ok || r.Draft || seen[r.Tag] || len(r.Assets) == 0 { return nil, errors.New("invalid indexed release") }
		_ = v
		seen[r.Tag] = true
		for _, a := range r.Assets {
			if !allowedPart(a.Name) || !digestRE.MatchString(a.Digest) || a.Size <= 0 || a.Size > maxArchive ||
				a.URL != "https://github.com/"+repository+"/releases/download/"+r.Tag+"/"+a.Name {
				return nil, errors.New("invalid indexed asset")
			}
		}
	}
	return idx.Releases,nil
}

func fetchReleases(repository string, fetch func(string,int64)([]byte,error)) ([]release,error) {
	if !repoRE.MatchString(repository) || strings.HasSuffix(repository, ".") { return nil, errors.New("invalid release repository") }
	raw, err := fetch("https://raw.githubusercontent.com/"+repository+"/main/release-index.json", 4<<20)
	if err == nil {
		rs, e := decodeReleaseIndex(raw, repository)
		if e != nil { return nil, fmt.Errorf("release index: %w", e) }
		return rs,nil
	}
	// Older registered addon projects may not have an index yet. Only use
	// their normal API on a missing index, not on access denial or corruption.
	var status *httpStatusError
	if !errors.As(err, &status) || status.code != 404 { return nil, err }
	raw, err = fetch("https://api.github.com/repos/"+repository+"/releases?per_page=100", 4<<20)
	if err != nil { return nil, err }
	var rs []release
	if err = json.Unmarshal(raw,&rs); err != nil { return nil,err }
	return rs,nil
}
