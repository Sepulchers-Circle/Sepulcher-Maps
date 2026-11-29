package main

import (
	"context"
	"io"
	"net"
	"net/http"
	"time"
)

const (
	metadataTimeout = 10 * time.Second
	assetTimeout = 180 * time.Second
	downloadRate = 256 * 1024
	downloadChunk = 16 * 1024
)

func companionTransport() *http.Transport {
	t := http.DefaultTransport.(*http.Transport).Clone()
	t.DialContext = (&net.Dialer{Timeout: 5 * time.Second, KeepAlive: 30 * time.Second}).DialContext
	t.TLSHandshakeTimeout = 5 * time.Second
	t.ResponseHeaderTimeout = 8 * time.Second
	return t
}

func requestContext(asset bool) (context.Context, context.CancelFunc) {
	timeout := metadataTimeout
	if asset {
		timeout = assetTimeout
	}
	return context.WithTimeout(context.Background(), timeout)
}

// Pace application reads; the OS and TLS can buffer small bursts.
// The deadline covers both network reads and pacing waits.
type pacedReader struct {
	source io.Reader
	wait func(time.Duration) error
}

func (r *pacedReader) Read(p []byte) (int, error) {
	if len(p) > downloadChunk {
		p = p[:downloadChunk]
	}
	n, err := r.source.Read(p)
	if n > 0 {
		if e := r.wait(time.Duration(n) * time.Second / downloadRate); e != nil {
			return n, e
		}
	}
	return n, err
}

func waitForRead(ctx context.Context, d time.Duration) error {
	timer := time.NewTimer(d)
	defer timer.Stop()
	select {
	case <-ctx.Done():
		return ctx.Err()
	case <-timer.C:
		return ctx.Err()
	}
}
